// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/operand_end.h"

#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/STLExtras.h"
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

auto DiscardOperandEnd(Context& context, SemIR::InstId operand_id) -> void {
  context.operand_ends().Erase(operand_id);
}

auto SetCallOperands(Context& context, SemIR::InstId object_id,
                     llvm::ArrayRef<SemIR::InstId> arg_ids) -> void {
  CallOperands operands;
  if (object_id.has_value()) {
    operands.operand_ids.push_back(object_id);
  }
  llvm::append_range(operands.operand_ids, arg_ids);

  // Nothing follows the last operand.
  bool is_complete = !operands.operand_ids.empty();
  if (is_complete) {
    for (auto operand_id : llvm::drop_end(operands.operand_ids)) {
      if (auto end = context.operand_ends().Lookup(operand_id)) {
        operands.ends.push_back(end.value());
      } else {
        is_complete = false;
      }
    }
  }
  for (auto operand_id : operands.operand_ids) {
    DiscardOperandEnd(context, operand_id);
  }
  context.call_operands() = is_complete ? std::move(operands) : CallOperands();
}

OperandConversions::OperandConversions(
    Context* context, llvm::ArrayRef<SemIR::InstId> operand_ids)
    : context_(context) {
  // One operand needs no end. This is also the list of a conversion call.
  if (operand_ids.size() < 2) {
    return;
  }
  auto& operands = context->call_operands();
  llvm::ArrayRef<SemIR::InstId> call_operand_ids = operands.operand_ids;
  if (operand_ids.size() <= call_operand_ids.size() &&
      operand_ids == call_operand_ids.take_back(operand_ids.size())) {
    llvm::append_range(
        ends_, llvm::ArrayRef(operands.ends).take_back(operand_ids.size() - 1));
    operands = CallOperands();
  }
}

auto OperandConversions::Convert(llvm::function_ref<auto()->void> convert)
    -> void {
  auto index = next_index_++;
  if (index >= ends_.size()) {
    convert();
    return;
  }
  Conversion conversion = {.end = ends_[index]};

  auto& blocks = context_->inst_block_stack();
  auto& scopes = context_->scope_stack();
  // The first block has an ID so that it can be found if it is finished.
  auto first_block_id = context_->inst_blocks().AddPlaceholder();
  auto num_blocks = context_->region_stack().PeekRegion().size();
  auto cleanup_depth = scopes.cleanup_scope_depth();
  blocks.Push(first_block_id);
  convert();

  conversion.block_ids = context_->region_stack().TakeBlocksSince(num_blocks);
  auto& last_inst_ids = conversion.block_ids.empty()
                            ? conversion.inst_ids
                            : conversion.last_block_inst_ids;
  llvm::append_range(last_inst_ids, blocks.PeekCurrentBlockContents());
  blocks.PopAndDiscard();
  if (!conversion.block_ids.empty()) {
    llvm::append_range(conversion.inst_ids,
                       context_->inst_blocks().Get(first_block_id));
  }

  // The order within the conversion is that of its calls. The later operands
  // have calls with a lower index, so give all of these the index of the end.
  conversion.cleanup_ids = GetCleanupsInOrder(*context_, cleanup_depth);
  for (auto cleanup_id : conversion.cleanup_ids) {
    context_->cleanup_completion_indices().Update(cleanup_id,
                                                  conversion.end.num_insts - 1);
  }
  scopes.DiscardCleanupsSince(cleanup_depth);
  conversions_.push_back(std::move(conversion));
}

auto OperandConversions::Finish() -> void {
  // From the last one, so that an insertion doesn't move the end of another
  // one. Two operands can have the same last instruction.
  for (const auto& conversion : llvm::reverse(conversions_)) {
    Insert(conversion);
    context_->scope_stack().InsertCleanups(conversion.end.cleanup_depth,
                                           conversion.cleanup_ids);
  }
  conversions_.clear();
}

auto OperandConversions::Insert(const Conversion& conversion) -> void {
  if (conversion.inst_ids.empty()) {
    return;
  }
  auto& blocks = context_->inst_block_stack();
  auto find_end = [&](llvm::ArrayRef<SemIR::InstId> inst_ids) -> size_t {
    // Look from the back, where the operands are.
    for (size_t i = inst_ids.size(); i > 0; --i) {
      if (inst_ids[i - 1] == conversion.end.last_inst_id) {
        return i;
      }
    }
    return 0;
  };

  // The operand is in the current block, or in one that a later operand
  // finished.
  auto block_id = SemIR::InstBlockId::None;
  llvm::SmallVector<SemIR::InstId> inst_ids(blocks.PeekCurrentBlockContents());
  auto end = find_end(inst_ids);
  if (end == 0) {
    for (auto id : llvm::reverse(context_->region_stack().PeekRegion())) {
      end = find_end(context_->inst_blocks().Get(id));
      if (end != 0) {
        block_id = id;
        inst_ids.assign(context_->inst_blocks().Get(id).begin(),
                        context_->inst_blocks().Get(id).end());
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
    if (is_current) {
      blocks.ReplaceCurrentBlockContents(inst_ids);
    } else {
      context_->inst_blocks().ReplaceContents(block_id, inst_ids);
    }
    return;
  }

  // Split the block. What follows the operand moves to the last block of the
  // conversion, where its paths converge.
  auto last_block_id = conversion.block_ids.back();
  llvm::SmallVector<SemIR::InstId> last_inst_ids(
      conversion.last_block_inst_ids);
  llvm::append_range(last_inst_ids, tail);
  if (is_current) {
    block_id = blocks.PeekOrAdd();
    blocks.ReplaceCurrentBlockContents(inst_ids);
    blocks.Pop();
    blocks.Push(last_block_id, last_inst_ids);
  } else {
    context_->inst_blocks().ReplaceContents(block_id, inst_ids);
    context_->inst_blocks().ReplacePlaceholder(last_block_id, last_inst_ids);
  }
  context_->region_stack().InsertAfter(block_id, conversion.block_ids);
}

}  // namespace Carbon::Check
