// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CONTROL_FLOW_H_
#define CARBON_TOOLCHAIN_CHECK_CONTROL_FLOW_H_

#include <initializer_list>
#include <limits>
#include <optional>

#include "toolchain/check/context.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/scope_stack.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/parse/typed_nodes.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"

namespace Carbon::Check {

// Adds a `Branch` instruction branching to a new instruction block, and
// returns the ID of the new block. All paths to the branch target must go
// through the current block, though not necessarily through this branch.
auto AddDominatedBlockAndBranch(Context& context, Parse::NodeId node_id)
    -> SemIR::InstBlockId;

// Adds a `Branch` instruction branching to a new instruction block with a
// value, and returns the ID of the new block. All paths to the branch target
// must go through the current block.
auto AddDominatedBlockAndBranchWithArg(Context& context, Parse::NodeId node_id,
                                       SemIR::InstId arg_id)
    -> SemIR::InstBlockId;

// Adds a `BranchIf` instruction branching to a new instruction block, and
// returns the ID of the new block. All paths to the branch target must go
// through the current block.
auto AddDominatedBlockAndBranchIf(Context& context, Parse::NodeId node_id,
                                  SemIR::InstId cond_id) -> SemIR::InstBlockId;

// Handles recovergence of control flow. Adds branches from the top
// `num_blocks` on the instruction block stack to a new block, pops the
// existing blocks, pushes the new block onto the instruction block stack,
// and adds it to the most recently pushed region.
auto AddConvergenceBlockAndPush(Context& context, Parse::NodeId node_id,
                                int num_blocks) -> void;

// Handles recovergence of control flow with a result value. Adds branches
// from the top few blocks on the instruction block stack to a new block, pops
// the existing blocks,  pushes the new block onto the instruction block
// stack, and adds it to the most recently pushed region. The number of blocks
// popped is the size of `block_args`, and the corresponding result values are
// the elements of `block_args`. Returns an instruction referring to the
// result value.
auto AddConvergenceBlockWithArgAndPush(
    Context& context, Parse::NodeId node_id,
    std::initializer_list<SemIR::InstId> block_args) -> SemIR::InstId;

// Sets the constant value of a block argument created as the result of a
// branch.  `select_id` should be a `BlockArg` that selects between two
// values. `cond_id` is the condition, `if_false` is the value to use if the
// condition is false, and `if_true` is the value to use if the condition is
// true.  We don't track enough information in the `BlockArg` inst for
// `TryEvalInst` to do this itself.
auto SetBlockArgResultBeforeConstantUse(Context& context,
                                        SemIR::InstId select_id,
                                        SemIR::InstId cond_id,
                                        SemIR::InstId if_true,
                                        SemIR::InstId if_false) -> void;

// Returns whether the current position in the current block is reachable.
auto IsCurrentPositionReachable(Context& context) -> bool;

// Determines whether the instruction requires cleanup and, if so, adds it for
// cleanup blocks. Note for example that a class may not need destruction when
// neither it nor its members have `destroy` functions.
auto MaybeAddCleanupForInst(Context& context, SemIR::InstId inst_id) -> void;

// Returns whether a cleanup registered on the scope stack is a delayed action
// in a template, whose temporaries are known only in a specific, rather than an
// instruction to destroy (`AddActionCleanupIfInFunctionBody`).
auto IsActionCleanup(Context& context, SemIR::InstId cleanup_id) -> bool;

// Returns the cleanups added since `depth`, in the order in which their objects
// were completed.
auto GetCleanupsInOrder(Context& context, ScopeStack::CleanupScopeDepth depth)
    -> llvm::SmallVector<SemIR::InstId>;

// Orders the call results recorded within one delayed action. A result
// supplied by another action can be a SpliceBlock, which ends a run of
// adjacent calls. DestroyTemporariesAction runs the saved block in reverse.
auto SaveDelayedActionCleanups(Context& context,
                               ScopeStack::CleanupScopeDepth depth)
    -> SemIR::InstBlockId;

// Adds an instruction that has cleanup associated.
template <typename InstT, typename LocT>
  requires(InstT::Kind.has_cleanup() && std::convertible_to<LocT, SemIR::LocId>)
auto AddInstWithCleanup(Context& context, LocT loc, InstT inst)
    -> SemIR::InstId {
  auto inst_id = AddInst(context, SemIR::LocIdAndInst(loc, inst));
  MaybeAddCleanupForInst(context, inst_id);
  return inst_id;
}

// Adds an instruction that has cleanup associated.
template <typename InstT, typename LocT>
  requires(InstT::Kind.has_cleanup() && std::convertible_to<LocT, SemIR::LocId>)
auto AddInstWithCleanupInNoBlock(Context& context, LocT loc, InstT inst)
    -> SemIR::InstId {
  auto inst_id = AddInstInNoBlock(context, SemIR::LocIdAndInst(loc, inst));
  MaybeAddCleanupForInst(context, inst_id);
  return inst_id;
}

// Adds any cleanups for temporaries within the current statement and discards
// them from cleanup tracking.
auto AddAndDiscardTemporaryCleanups(Context& context) -> void;

// Adds any cleanups for variables and temporaries within the current scope and
// discards them from cleanup tracking.
auto AddAndDiscardScopeCleanups(Context& context) -> void;

// Begins a conditionally evaluated operand of an expression, such as an arm of
// an `if` expression or the right-hand operand of a short-circuit operator,
// whose block has just been pushed. The operand owns the cleanups registered
// while it is checked: its block is evaluated only when the branch into it is
// taken, so a temporary created there can be destroyed neither in a sibling
// operand's block nor in the convergence block, where no evaluation of it
// dominates the destroy call. Instead the temporaries are destroyed at the end
// of the operand's block by `EndConditionalExprOperand`, before the branch to
// the convergence block, the way an `if` statement's condition destroys its
// temporaries before branching (`AddAndDiscardTemporaryCleanups`). An operand
// that ends in a `return`, which destroys them, ends with
// `EndReturningExprOperand` instead. Does nothing outside a function, where
// control flow expressions are diagnosed.
//
// TODO: Instead, conditionalize the cleanups so that they run at the end of the
// full-expression in the same cases where the operand was evaluated.
auto BeginConditionalExprOperand(Context& context) -> void;

// Ends the conditionally evaluated operand begun by
// `BeginConditionalExprOperand`, whose value is `value_id`: destroys the
// operand's temporaries and pops its cleanup scope. Returns false after
// diagnosing an operand whose value could refer into those temporaries: a value
// of a type without a by-copy value representation is backed by the object it
// was formed from, which may be one of them. When every cleanup is a delayed
// action's, whose temporaries are known only in a specific, that question is
// left to the specific: its `DestroyTemporariesAction` carries the value's type
// and reports the same `TODO` there, and this returns true.
//
// In an `if` expression inside a pack expansion, an arm's delayed actions are
// instead discarded without a diagnostic. Their temporaries can still be used
// after the arm ends, even through a value passed by copy.
auto EndConditionalExprOperand(Context& context, Parse::NodeId node_id,
                               SemIR::InstId value_id) -> bool;

// Ends the conditionally evaluated operand begun by
// `BeginConditionalExprOperand`, whose block ended in a `return`. The `return`
// has destroyed the operand's temporaries along with everything else in the
// function (`AddReturnInstWithCleanups`), so this only stops tracking them.
auto EndReturningExprOperand(Context& context) -> void;

// Adds a branch to the given target block, which should be in the current scope
// or an enclosing scope, along with cleanups for all variables and temporaries
// created since the given depth, which should be the cleanup depth of the
// branch target.
auto AddBranchWithCleanups(Context& context, SemIR::LocId loc_id,
                           SemIR::InstBlockId target_id,
                           ScopeStack::CleanupScopeDepth depth) -> void;

// Destroys the temporaries that the current region of a pattern's expression
// has made, at the end of its current block. Whether the region runs is not
// known where the scope ends: a payload's expressions run only if the
// discriminant matched. The value of the expression must not refer to the
// temporaries.
auto AddAndDiscardPatternExprCleanups(Context& context) -> void;

// Ends the current block with the branch that is taken when the condition of a
// preceding `BranchIf` is false, and returns the ID of the new target block.
// The branch leaves the scope: if objects have been created since the given
// depth, it goes through a block of its own that destroys them. All paths to
// the target must go through the current block. The caller pops the block that
// this leaves on the instruction block stack.
auto AddDominatedBlockAndBranchWithCleanups(Context& context,
                                            Parse::NodeId node_id,
                                            ScopeStack::CleanupScopeDepth depth)
    -> SemIR::InstBlockId;

// Returns the completion index of an object initialized by a call, or
// nullopt if its cleanup must stay in registration order.
auto GetCallCleanupIndex(Context& context, SemIR::InstId id)
    -> std::optional<int32_t>;

// Uses the same index for a registered cleanup and a still-pending call.
// For other objects, retain the raw index used on early return.
auto GetCleanupIndex(Context& context, SemIR::InstId id) -> int32_t;

// An object that an unfinished expression has made and not yet converted. It
// gets a cleanup only when it is converted, so an early return in the middle of
// the expression destroys it as a pending object.
struct PendingObject {
  // The initializing expression, or one of dependent category that can be an
  // initializing expression in a specific.
  SemIR::InstId init_id;
  // The left operand of the expression, if the object can be a part of a
  // literal that is assigned to it, and otherwise `None`. If the assignment
  // initializes the left operand in place, the object is a part of it already
  // and is destroyed with it.
  SemIR::InstId lhs_id;
};

// An early return in the middle of an expression.
struct EarlyReturn {
  // The pending objects, in the order in which they were made.
  llvm::SmallVector<PendingObject> pending;
  // The first finished part of a literal that is the operand of a `return`, if
  // there is one. The parts are in the storage of the function's result, so the
  // early return has to destroy them before it makes its own result there. To
  // keep the order, it then also destroys what was made after this part, up to
  // `last_index`. Use the same completion index as for the pending object.
  int32_t first_part_index = std::numeric_limits<int32_t>::max();
  // Keep the raw upper bound of the operands before the one returning early.
  // This includes any instructions added while converting those operands,
  // even when their objects finished initialization earlier.
  int32_t last_index = 0;
};

// Adds cleanups for the objects of the function that `early_return` destroys
// before the function's result is made or, if `before_result` is false, after.
auto AddEarlyReturnCleanups(Context& context, SemIR::LocId loc_id,
                            const EarlyReturn& early_return, bool before_result)
    -> void;

// Adds a return instruction, along with cleanups for all live variables or
// temporaries in the current function, except for the variable that `return
// var` returns. If no instruction is passed, it defaults to `SemIR::Return{}`.
// Returns the return instruction. For an `early_return`, this leaves out what
// is destroyed before the result is made.
auto AddReturnInstWithCleanups(Context& context,
                               SemIR::LocIdAndInst loc_id_and_inst,
                               const EarlyReturn& early_return = {})
    -> SemIR::InstId;

template <typename LocT>
auto AddReturnInstWithCleanups(Context& context, LocT loc) -> SemIR::InstId {
  return AddReturnInstWithCleanups(context,
                                   SemIR::LocIdAndInst(loc, SemIR::Return{}));
}
template <typename LocT>
auto AddReturnInstWithCleanups(Context& context, LocT loc,
                               SemIR::ReturnExpr inst) -> SemIR::InstId {
  return AddReturnInstWithCleanups(context, SemIR::LocIdAndInst(loc, inst));
}

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CONTROL_FLOW_H_
