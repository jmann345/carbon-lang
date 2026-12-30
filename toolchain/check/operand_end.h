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

// Forgets the end of `operand_id`, if it has one. It is then converted after
// all operands.
auto DiscardOperandEnd(Context& context, SemIR::InstId operand_id) -> void;

// The conversions of a list of operands: each at the end of its operand, or all
// after the last operand if the end of one that others follow is not known. A
// mix of both would convert an operand before an earlier one.
class OperandConversions {
 public:
  // `operand_ids` are in the order of evaluation. An operand can be `None`, for
  // a parameter without an argument.
  explicit OperandConversions(Context* context,
                              llvm::ArrayRef<SemIR::InstId> operand_ids);

  // Converts `operand_id` by calling `convert`. Must be called in the order of
  // evaluation.
  auto Convert(SemIR::InstId operand_id,
               llvm::function_ref<auto()->void> convert) -> void;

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
  llvm::SmallVector<Conversion, 0> conversions_;
};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_OPERAND_END_H_
