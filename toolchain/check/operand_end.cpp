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
      OperandEnd{.last_inst_id = inst_ids.back(),
                 .num_insts = static_cast<int32_t>(context.insts().size()),
                 .cleanup_depth = context.scope_stack().cleanup_scope_depth()});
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

  // Nothing follows the last operand.
  context.operand_ends().Erase(operands.operand_ids.back());
  for (auto operand_id : operands.operand_ids) {
    if (auto end = context.operand_ends().Lookup(operand_id)) {
      operands.ends.push_back(end.value());
      context.operand_ends().Erase(operand_id);
    }
  }
  if (operands.ends.size() + 1 == operands.operand_ids.size()) {
    context.call_operands() = std::move(operands);
  }
}

// The conversion of an operand, taken out of the block that it was added to.
struct OperandConversion {
  OperandEnd end;
  // The instructions that follow `end.last_inst_id`.
  llvm::SmallVector<SemIR::InstId> inst_ids;
  // If the conversion branches, the other blocks. The last one is where its
  // paths converge, and is not finished. It has `last_block_inst_ids`.
  llvm::SmallVector<SemIR::InstBlockId> block_ids;
  llvm::SmallVector<SemIR::InstId> last_block_inst_ids;
  llvm::SmallVector<SemIR::InstId> cleanup_ids;
};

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

// Calls `convert` and takes out what it added.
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

  conversion.block_ids = context.region_stack().TakeBlocksSince(num_blocks);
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

// Adds the instructions and blocks of a conversion at the end of its operand.
static auto InsertConversion(Context& context,
                             const OperandConversion& conversion) -> void {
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

auto ConvertOperands(Context& context,
                     llvm::ArrayRef<SemIR::InstId> operand_ids,
                     llvm::function_ref<auto(size_t)->void> convert) -> void {
  auto ends = TakeEnds(context, operand_ids);
  llvm::SmallVector<OperandConversion, 0> conversions;
  for (size_t i : llvm::seq(operand_ids.size())) {
    if (i < ends.size()) {
      conversions.push_back(
          TakeConversion(context, ends[i], [&] { convert(i); }));
    } else {
      convert(i);
    }
  }
  // From the last one, so that an insertion doesn't move the end of another
  // one. Two operands can have the same last instruction.
  for (const auto& conversion : llvm::reverse(conversions)) {
    InsertConversion(context, conversion);
    context.scope_stack().InsertCleanups(conversion.end.cleanup_depth,
                                         conversion.cleanup_ids);
  }
}

}  // namespace Carbon::Check
