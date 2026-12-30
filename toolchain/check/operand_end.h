// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_
#define CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_

#include <optional>

#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/STLFunctionalExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/scope_stack.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

class Context;
class PendingBlock;

// The place after the last instruction of an operand. The operand is converted
// there, before the next one is evaluated, although its target is only known
// when all operands were checked.
//
// Only an instruction identifies the place. The block that holds it can be
// finished, or split by the conversion of another operand, before it is used.
struct OperandEnd {
  SemIR::InstId operand_id;
  SemIR::InstId last_inst_id;
  // The number of instructions that existed at the end. The calls of this
  // operand have a lower index, and those of the next ones do not.
  int32_t num_insts;
  // The cleanups that existed at the end.
  ScopeStack::CleanupScopeDepth cleanup_depth;
};

// Records the end of `operand_id`, which was evaluated last.
auto RecordOperandEnd(Context& context, SemIR::InstId operand_id) -> void;

// The operands of the call that is being built, in the order of evaluation, and
// the ends of all but the last one, which nothing follows.
//
// The ends belong to the list and not to an operand. The conversion of an
// operand can be a call that has the same operand, for example as its `self`.
// That call must not use the end.
struct CallOperands {
  llvm::SmallVector<SemIR::InstId> operand_ids;
  llvm::SmallVector<OperandEnd> ends;
};

// Moves the recorded ends of the object of a method call and of `arg_ids` to
// `context.call_operands()`, unless one that others follow has no end. No end
// stays recorded.
auto SetCallOperands(Context& context, SemIR::InstId callee_id,
                     llvm::ArrayRef<SemIR::InstId> arg_ids) -> void;

// The ends belong to the literal, which may be nested in another literal or
// passed as an argument. The first conversion can be in its first element.
struct LiteralOperands {
  llvm::SmallVector<OperandEnd> ends;
  std::optional<OperandEnd> first_end;
};

// Saves the ends of the elements until the literal's conversion is known.
auto SetLiteralOperands(Context& context, SemIR::InstId literal_id,
                        SemIR::InstBlockId elements_id) -> void;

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

using OperandConversionList = llvm::SmallVector<OperandConversion, 0>;

// Collects the conversions of one list of operands. The caller can visit fields
// in destination order. All insertions, including those of nested literals, use
// source order and wait until the outermost conversion has its block back.
class OperandConversions {
 public:
  OperandConversions(Context& context, llvm::SmallVector<OperandEnd> ends);
  OperandConversions(Context& context, SemIR::InstId literal_id, bool diagnose);
  OperandConversions(const OperandConversions&) = delete;
  auto operator=(const OperandConversions&) -> OperandConversions& = delete;
  ~OperandConversions();

  auto Convert(size_t index, llvm::function_ref<auto()->void> convert) -> void;

  // Pending storage must precede the first conversion that can write into it.
  auto first_end() const -> std::optional<OperandEnd> {
    return operands_.first_end;
  }
  auto PlaceStorage(PendingBlock& block) -> void;

 private:
  Context* context_;
  LiteralOperands operands_;
  // One list for each source operand, including the last, which may itself
  // have elements to convert.
  llvm::SmallVector<OperandConversionList, 0> conversions_;
};

// Convert a pending return in its own cleanup scope. Returns the block to
// splice before destruction of the locals. Element conversions go back to
// the blocks where their operands were evaluated.
auto ConvertPendingReturn(Context& context,
                          const ScopeStack::PendingReturn& pending,
                          llvm::function_ref<auto()->void> convert)
    -> SemIR::InstBlockId;

// Converts a list of operands by calling `convert` with the index of each, in
// the order of evaluation. Each is converted at its end, or all of them after
// the last operand. A mix of both would convert an operand before an earlier
// one.
//
// The ends are those of `context.call_operands()`, if `operand_ids` are these
// operands or all but the first ones: a call doesn't convert the arguments of a
// C++ template, or an object that a function without `self` is called through.
// For any other list, such as one with a pack in place of its elements, all
// operands are converted after the last one.
auto ConvertOperands(Context& context,
                     llvm::ArrayRef<SemIR::InstId> operand_ids,
                     llvm::function_ref<auto(size_t)->void> convert) -> void;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_
