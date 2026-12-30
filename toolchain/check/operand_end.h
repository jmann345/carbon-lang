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
