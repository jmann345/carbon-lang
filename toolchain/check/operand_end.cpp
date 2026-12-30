// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/operand_end.h"

#include <algorithm>
#include <utility>

#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/Sequence.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/pending_block.h"

namespace Carbon::Check {

auto RecordOperandEnd(Context& context, SemIR::InstId operand_id) -> void {
  // Unreachable code is not kept, and there are no blocks outside a function.
  if (!operand_id.has_value() || operand_id == SemIR::ErrorInst::InstId ||
      !context.scope_stack().IsInFunctionScope() ||
      !context.scope_stack().IsCleanupScope() ||
      context.region_stack().empty() ||
      !context.inst_block_stack().is_current_block_reachable()) {
    return;
  }
  auto inst_ids = context.inst_block_stack().PeekCurrentBlockContents();
  if (inst_ids.empty()) {
    return;
  }
  context.operand_ends().Update(
      operand_id,
      OperandEnd{.operand_id = operand_id,
                 .last_inst_id = inst_ids.back(),
                 .num_insts = static_cast<int32_t>(context.insts().size()),
                 .cleanup_depth = context.scope_stack().cleanup_scope_depth()});
}

// Take all the ends. Even with a trailing comma, the last end is unused.
static auto TakeRecordedEnds(Context& context,
                             llvm::ArrayRef<SemIR::InstId> operand_ids)
    -> llvm::SmallVector<OperandEnd> {
  llvm::SmallVector<OperandEnd> ends;
  context.operand_ends().Erase(operand_ids.back());
  for (auto operand_id : operand_ids.drop_back()) {
    if (auto end = context.operand_ends().Lookup(operand_id)) {
      ends.push_back(end.value());
      context.operand_ends().Erase(operand_id);
    }
  }
  // A missing end, for example before `?`, delays the whole list. A nested
  // literal must not convert early and write to storage that isn't ready.
  if (ends.size() + 1 != operand_ids.size()) {
    auto work = llvm::to_vector(operand_ids);
    while (!work.empty()) {
      auto id = work.pop_back_val();
      if (context.literal_operands().Erase(id)) {
        auto lit = context.insts().GetAs<SemIR::AnyCompoundLiteral>(id);
        llvm::append_range(work, context.inst_blocks().Get(lit.elements_id));
      }
    }
  }
  return ends;
}

auto SetCallOperands(Context& context, SemIR::InstId callee_id,
                     llvm::ArrayRef<SemIR::InstId> arg_ids) -> void {
  CallOperands operands;
  if (auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
          context.sem_ir(), callee_id, SemIR::SpecificId::None)) {
    operands.operand_ids.push_back(bound_method->object_id);
  }
  llvm::append_range(operands.operand_ids, arg_ids);
  if (operands.operand_ids.empty()) {
    return;
  }

  operands.ends = TakeRecordedEnds(context, operands.operand_ids);
  if (operands.ends.size() + 1 == operands.operand_ids.size()) {
    context.call_operands() = std::move(operands);
  }
}

auto SetLiteralOperands(Context& context, SemIR::InstId literal_id,
                        SemIR::InstBlockId elements_id) -> void {
  auto elements = context.inst_blocks().Get(elements_id);
  if (elements.empty()) {
    return;
  }
  LiteralOperands operands = {.ends = TakeRecordedEnds(context, elements)};
  if (operands.ends.size() + 1 != elements.size()) {
    return;
  }
  if (auto first = context.literal_operands().Lookup(elements.front())) {
    operands.first_end = first.value().first_end;
  } else if (!operands.ends.empty()) {
    operands.first_end = operands.ends.front();
  } else {
    return;
  }
  context.literal_operands().Insert(literal_id, std::move(operands));
}

// Takes the ends of the operands from `context.call_operands()`, without one
// for the last operand. Returns none if they are not for this list.
static auto TakeEnds(Context& context,
                     llvm::ArrayRef<SemIR::InstId> operand_ids)
    -> llvm::SmallVector<OperandEnd> {
  auto& operands = context.call_operands();
  llvm::ArrayRef<SemIR::InstId> call_operand_ids = operands.operand_ids;
  // One operand needs no end. This is also the list of a conversion call.
  if (operand_ids.size() < 2 || operand_ids.size() > call_operand_ids.size() ||
      operand_ids != call_operand_ids.take_back(operand_ids.size())) {
    return {};
  }
  auto ends = std::exchange(operands, {}).ends;
  ends.erase(ends.begin(), ends.end() - (operand_ids.size() - 1));
  return ends;
}

static auto TakeConversion(Context& context, OperandEnd end,
                           llvm::function_ref<auto()->void> convert)
    -> OperandConversion {
  OperandConversion conversion = {.end = end};
  auto& blocks = context.inst_block_stack();
  auto& scopes = context.scope_stack();
  // The first block has an ID so that it can be found if it is finished.
  auto first_block_id = context.inst_blocks().AddPlaceholder();
  auto num_blocks = context.region_stack().PeekRegion().size();
  auto cleanup_depth = scopes.cleanup_scope_depth();
  blocks.Push(first_block_id);
  convert();

  if (context.region_stack().PeekRegion().size() != num_blocks) {
    conversion.block_ids = context.region_stack().TakeBlocksSince(num_blocks);
  }
  auto& last_inst_ids = conversion.block_ids.empty()
                            ? conversion.inst_ids
                            : conversion.last_block_inst_ids;
  llvm::append_range(last_inst_ids, blocks.PeekCurrentBlockContents());
  blocks.PopAndDiscard();
  if (!conversion.block_ids.empty()) {
    llvm::append_range(conversion.inst_ids,
                       context.inst_blocks().Get(first_block_id));
  }

  // The order within the conversion is that of its calls. The later operands
  // have calls with a lower index, so give all of these the index of the end.
  conversion.cleanup_ids = GetCleanupsInOrder(context, cleanup_depth);
  for (auto cleanup_id : conversion.cleanup_ids) {
    context.cleanup_completion_indices().Update(cleanup_id, end.num_insts - 1);
  }
  scopes.DiscardCleanupsSince(cleanup_depth);
  return conversion;
}

// Insert after the operand's last instruction, or before a return splice.
static auto InsertConversion(Context& context,
                             const OperandConversion& conversion,
                             bool before_anchor = false) -> void {
  if (conversion.inst_ids.empty()) {
    return;
  }
  auto& blocks = context.inst_block_stack();
  // Looks from the back, where the operands are. Returns 0 if it isn't there.
  auto find_end = [&](llvm::ArrayRef<SemIR::InstId> inst_ids) -> size_t {
    return inst_ids.rend() - std::find(inst_ids.rbegin(), inst_ids.rend(),
                                       conversion.end.last_inst_id);
  };

  // The operand is in the current block, or in one that a later operand
  // finished.
  auto block_id = SemIR::InstBlockId::None;
  llvm::SmallVector<SemIR::InstId> inst_ids(blocks.PeekCurrentBlockContents());
  auto end = find_end(inst_ids);
  if (end == 0) {
    for (auto id : llvm::reverse(context.region_stack().PeekRegion())) {
      end = find_end(context.inst_blocks().Get(id));
      if (end != 0) {
        block_id = id;
        inst_ids = llvm::to_vector(context.inst_blocks().Get(id));
        break;
      }
    }
    CARBON_CHECK(end != 0, "no block has the end of the operand {0}",
                 conversion.end.last_inst_id);
  }

  if (before_anchor) {
    --end;
  }
  bool is_current = !block_id.has_value();
  llvm::SmallVector<SemIR::InstId> tail(llvm::drop_begin(inst_ids, end));
  inst_ids.truncate(end);
  llvm::append_range(inst_ids, conversion.inst_ids);

  if (conversion.block_ids.empty()) {
    llvm::append_range(inst_ids, tail);
  }
  if (is_current) {
    blocks.ReplaceCurrentBlockContents(inst_ids);
  } else {
    context.inst_blocks().ReplaceContents(block_id, inst_ids);
  }
  if (conversion.block_ids.empty()) {
    return;
  }

  // Split the block. What follows the operand moves to the last block of the
  // conversion, where its paths converge.
  auto last_block_id = conversion.block_ids.back();
  auto last_inst_ids = conversion.last_block_inst_ids;
  llvm::append_range(last_inst_ids, tail);
  if (is_current) {
    block_id = blocks.PeekOrAdd();
    blocks.Pop();
    blocks.Push(last_block_id, last_inst_ids);
  } else {
    context.inst_blocks().ReplacePlaceholder(last_block_id, last_inst_ids);
  }
  context.region_stack().InsertAfter(block_id, conversion.block_ids);
}

OperandConversions::OperandConversions(Context& context,
                                       llvm::SmallVector<OperandEnd> ends)
    : context_(&context), operands_{.ends = std::move(ends)} {
  if (!operands_.ends.empty()) {
    conversions_.resize(operands_.ends.size() + 1);
  }
}

OperandConversions::OperandConversions(Context& context,
                                       SemIR::InstId literal_id, bool diagnose)
    : context_(&context) {
  // A probe must leave the ends for the selected conversion. The ends in a
  // template body aren't positions in the blocks of a delayed action.
  if (!diagnose || context.emitter().is_trapped() ||
      context.delayed_action_specific().specific_id.has_value()) {
    return;
  }
  if (auto literal = context.literal_operands().Lookup(literal_id)) {
    operands_ = std::move(literal.value());
    context.literal_operands().Erase(literal_id);
    conversions_.resize(operands_.ends.size() + 1);
  }
}

auto OperandConversions::PlaceStorage(PendingBlock& block) -> void {
  conversions_.front().push_back(TakeConversion(*context_, *operands_.first_end,
                                                [&] { block.InsertHere(); }));
}

auto OperandConversions::Convert(size_t index,
                                 llvm::function_ref<auto()->void> convert)
    -> void {
  if (conversions_.empty()) {
    convert();
    return;
  }
  auto& current = conversions_[index];
  auto* outer = std::exchange(context_->operand_conversions(), &current);
  if (index < operands_.ends.size()) {
    // The elements of this operand come before its own conversion.
    auto conversion = TakeConversion(*context_, operands_.ends[index], convert);
    current.push_back(std::move(conversion));
  } else {
    convert();
  }
  context_->operand_conversions() = outer;
}

OperandConversions::~OperandConversions() {
  if (auto* outer = context_->operand_conversions()) {
    for (auto& list : conversions_) {
      for (auto& conversion : list) {
        outer->push_back(std::move(conversion));
      }
    }
    return;
  }

  // From the last one, so that an insertion doesn't move the end of another
  // one. Two operands can have the same last instruction.
  for (const auto& list : llvm::reverse(conversions_)) {
    for (const auto& conversion : llvm::reverse(list)) {
      InsertConversion(*context_, conversion);
      context_->scope_stack().InsertCleanups(conversion.end.cleanup_depth,
                                             conversion.cleanup_ids);
    }
  }
}

auto ConvertPendingReturn(Context& context,
                          const ScopeStack::PendingReturn& pending,
                          llvm::function_ref<auto()->void> convert)
    -> SemIR::InstBlockId {
  // The function's region is still open. A statement expansion has its own
  // region, which lowering follows through its branches.
  auto& regions = context.region_stack();
  if (!pending.expansion_blocks.empty()) {
    llvm::ArrayRef<SemIR::InstBlockId> blocks = pending.expansion_blocks;
    regions.PushRegion(blocks.front());
    regions.AddToRegion(blocks.drop_front());
  }

  auto& scopes = context.scope_stack();
  auto base = scopes.cleanup_scope_depth();
  auto splice =
      OperandEnd{.operand_id = pending.expr_id,
                 .last_inst_id = pending.splice_id,
                 .num_insts = static_cast<int32_t>(context.insts().size()),
                 .cleanup_depth = base};
  OperandConversionList elements;
  auto result = TakeConversion(context, splice, [&] {
    // Only the expression's temporaries live here. The original return
    // already has the cleanups of its locals, after the splice.
    scopes.PushForSameRegion(ScopeStack::CleanupScopeKind::Owned);
    for (auto id : pending.temporary_ids) {
      scopes.PushCleanupFor(id);
    }

    // Collect the element conversions until the original blocks are visible.
    auto* outer = std::exchange(context.operand_conversions(), &elements);
    convert();
    context.operand_conversions() = outer;

    // Insert from the back so the offsets of earlier elements stay valid,
    // even for equal depths.
    for (const auto& element : llvm::reverse(elements)) {
      if (element.cleanup_ids.empty()) {
        continue;
      }
      auto offset =
          element.end.cleanup_depth.index - pending.cleanup_base.index;
      scopes.InsertCleanups(ScopeStack::CleanupScopeDepth(base.index + offset),
                            element.cleanup_ids);
    }
    AddAndDiscardTemporaryCleanups(context);
    scopes.Pop();
  });

  // An unreachable return was still checked, but its block was discarded.
  if (pending.reachable) {
    // A splice holds only a straight-line block. Split at the placeholder
    // when the final conversion or a cleanup branches.
    if (!result.block_ids.empty()) {
      InsertConversion(context, result, /*before_anchor=*/true);
    }
    for (const auto& element : llvm::reverse(elements)) {
      InsertConversion(context, element);
    }
  }
  if (!pending.expansion_blocks.empty()) {
    regions.PopAndDiscardRegion();
  }
  return result.block_ids.empty() ? context.inst_blocks().Add(result.inst_ids)
                                  : SemIR::InstBlockId::Empty;
}

auto ConvertOperands(Context& context,
                     llvm::ArrayRef<SemIR::InstId> operand_ids,
                     llvm::function_ref<auto(size_t)->void> convert) -> void {
  OperandConversions conversions(context, TakeEnds(context, operand_ids));
  for (size_t i : llvm::seq(operand_ids.size())) {
    conversions.Convert(i, [&] { convert(i); });
  }
}

}  // namespace Carbon::Check
