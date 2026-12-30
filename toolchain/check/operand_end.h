// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_
#define CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_

#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/STLFunctionalExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/scope_stack.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

class Context;

// The place after the last instruction of an operand. The operand is converted
// there, before the next one is evaluated, although its target is only known
// when all operands were checked.
//
// Only an instruction identifies the place. The block that holds it can be
// finished, or split by the conversion of another operand, before it is used.
struct OperandEnd {
  SemIR::InstId last_inst_id;
  // The number of instructions that existed at the end. The calls of this
  // operand have a lower index, and those of the next ones do not.
  int32_t num_insts;
  // The cleanups that existed at the end.
  ScopeStack::CleanupScopeDepth cleanup_depth;
};

// Records the end of `operand_id`, which was evaluated last.
auto RecordOperandEnd(Context& context, SemIR::InstId operand_id) -> void;

// Forgets the end of `operand_id`, if it has one.
auto DiscardOperandEnd(Context& context, SemIR::InstId operand_id) -> void;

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

// Moves the recorded ends of `object_id`, which can be `None`, and `arg_ids` to
// `context.call_operands()`. If an operand that others follow has no end, all
// of them are dropped. Either way, no end stays recorded.
auto SetCallOperands(Context& context, SemIR::InstId object_id,
                     llvm::ArrayRef<SemIR::InstId> arg_ids) -> void;

// The conversions of a list of operands: each at the end of its operand, or all
// after the last operand. A mix of both would convert an operand before an
// earlier one.
class OperandConversions {
 public:
  // Takes the ends from `context->call_operands()` if `operand_ids` are these
  // operands, or all but the first ones: a call doesn't convert the arguments
  // of a C++ template, or an object that a function without `self` is called
  // through. For any other list, such as one with a pack in place of its
  // elements, all operands are converted after the last one.
  explicit OperandConversions(Context* context,
                              llvm::ArrayRef<SemIR::InstId> operand_ids);

  // Converts the next operand by calling `convert`. Must be called for each
  // operand, in the order of evaluation.
  auto Convert(llvm::function_ref<auto()->void> convert) -> void;

  // Moves each conversion to the end of its operand.
  auto Finish() -> void;

 private:
  struct Conversion {
    OperandEnd end;
    // The instructions that follow `end.last_inst_id`.
    llvm::SmallVector<SemIR::InstId> inst_ids;
    // If the conversion branches, the other blocks. The last one is where its
    // paths converge, and is not finished. It has `last_block_inst_ids`.
    llvm::SmallVector<SemIR::InstBlockId> block_ids;
    llvm::SmallVector<SemIR::InstId> last_block_inst_ids;
    llvm::SmallVector<SemIR::InstId> cleanup_ids;
  };

  auto Insert(const Conversion& conversion) -> void;

  Context* context_;
  // The ends of the first operands. Empty if all are converted late.
  llvm::SmallVector<OperandEnd> ends_;
  size_t next_index_ = 0;
  llvm::SmallVector<Conversion, 0> conversions_;
};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_
