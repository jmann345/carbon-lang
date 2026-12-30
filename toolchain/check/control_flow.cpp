// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/control_flow.h"

#include <algorithm>
#include <initializer_list>
#include <optional>

#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVectorExtras.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/call.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/return.h"
#include "toolchain/check/scope_stack.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

template <typename BranchNode, typename... Args>
static auto AddDominatedBlockAndBranchImpl(Context& context,
                                           Parse::NodeId node_id, Args... args)
    -> SemIR::InstBlockId {
  if (!context.inst_block_stack().is_current_block_reachable()) {
    return SemIR::InstBlockId::Unreachable;
  }
  auto block_id = context.inst_blocks().AddPlaceholder();
  AddInst<BranchNode>(context, node_id, {block_id, args...});
  return block_id;
}

auto AddDominatedBlockAndBranch(Context& context, Parse::NodeId node_id)
    -> SemIR::InstBlockId {
  return AddDominatedBlockAndBranchImpl<SemIR::Branch>(context, node_id);
}

auto AddDominatedBlockAndBranchWithArg(Context& context, Parse::NodeId node_id,
                                       SemIR::InstId arg_id)
    -> SemIR::InstBlockId {
  return AddDominatedBlockAndBranchImpl<SemIR::BranchWithArg>(context, node_id,
                                                              arg_id);
}

auto AddDominatedBlockAndBranchIf(Context& context, Parse::NodeId node_id,
                                  SemIR::InstId cond_id) -> SemIR::InstBlockId {
  return AddDominatedBlockAndBranchImpl<SemIR::BranchIf>(context, node_id,
                                                         cond_id);
}

auto AddConvergenceBlockAndPush(Context& context, Parse::NodeId node_id,
                                int num_blocks) -> void {
  CARBON_CHECK(num_blocks >= 2, "no convergence");

  SemIR::InstBlockId new_block_id = SemIR::InstBlockId::Unreachable;
  for ([[maybe_unused]] auto _ : llvm::seq(num_blocks)) {
    if (context.inst_block_stack().is_current_block_reachable()) {
      if (new_block_id == SemIR::InstBlockId::Unreachable) {
        new_block_id = context.inst_blocks().AddPlaceholder();
      }
      CARBON_CHECK(node_id.has_value());
      AddInst<SemIR::Branch>(context, node_id, {.target_id = new_block_id});
    }
    context.inst_block_stack().Pop();
  }
  context.inst_block_stack().Push(new_block_id);
  context.region_stack().AddToRegion(new_block_id, node_id);
}

auto AddConvergenceBlockWithArgAndPush(
    Context& context, Parse::NodeId node_id,
    std::initializer_list<SemIR::InstId> block_args) -> SemIR::InstId {
  CARBON_CHECK(block_args.size() >= 2, "no convergence");

  SemIR::InstBlockId new_block_id = SemIR::InstBlockId::Unreachable;
  for (auto arg_id : block_args) {
    if (context.inst_block_stack().is_current_block_reachable()) {
      if (new_block_id == SemIR::InstBlockId::Unreachable) {
        new_block_id = context.inst_blocks().AddPlaceholder();
      }
      AddInst<SemIR::BranchWithArg>(
          context, node_id, {.target_id = new_block_id, .arg_id = arg_id});
    }
    context.inst_block_stack().Pop();
  }
  context.inst_block_stack().Push(new_block_id);
  context.region_stack().AddToRegion(new_block_id, node_id);

  // Acquire the result value.
  SemIR::TypeId result_type_id =
      context.insts().Get(*block_args.begin()).type_id();
  return AddInst<SemIR::BlockArg>(
      context, node_id, {.type_id = result_type_id, .block_id = new_block_id});
}

auto SetBlockArgResultBeforeConstantUse(Context& context,
                                        SemIR::InstId select_id,
                                        SemIR::InstId cond_id,
                                        SemIR::InstId if_true,
                                        SemIR::InstId if_false) -> void {
  CARBON_CHECK(context.insts().Is<SemIR::BlockArg>(select_id));

  // Determine the constant result based on the condition value.
  SemIR::ConstantId const_id = SemIR::ConstantId::NotConstant;
  auto cond_const_id = context.constant_values().Get(cond_id);
  if (!cond_const_id.is_concrete()) {
    // Symbolic or non-constant condition means a non-constant result.
  } else if (auto literal =
                 context.constant_values().TryGetInstAs<SemIR::BoolLiteral>(
                     cond_const_id)) {
    const_id = context.constant_values().Get(
        literal.value().value.ToBool() ? if_true : if_false);
  } else {
    CARBON_CHECK(cond_const_id == SemIR::ErrorInst::ConstantId,
                 "Unexpected constant branch condition.");
    const_id = SemIR::ErrorInst::ConstantId;
  }

  if (const_id.is_constant()) {
    CARBON_VLOG_TO(context.vlog_stream(), "Constant: {0} -> {1}\n",
                   context.insts().Get(select_id),
                   context.constant_values().GetInstId(const_id));
    context.constant_values().Set(select_id, const_id);
    // `AddInst` attached the result before it had a constant value, so attach
    // a symbolic one now, as `AddInst` does, for each specific to evaluate.
    if (context.constant_values().DependsOnGenericParameter(const_id)) {
      AttachDependentConstantToCurrentGeneric(context, select_id);
    }
  }
}

auto IsCurrentPositionReachable(Context& context) -> bool {
  if (!context.inst_block_stack().is_current_block_reachable()) {
    return false;
  }

  // Our current position is at the end of a reachable block. That position is
  // reachable unless the previous instruction is a terminator instruction.
  auto block_contents = context.inst_block_stack().PeekCurrentBlockContents();
  if (block_contents.empty()) {
    return true;
  }
  const auto& last_inst = context.insts().Get(block_contents.back());
  return last_inst.kind().terminator_kind() !=
         SemIR::TerminatorKind::Terminator;
}

auto MaybeAddCleanupForInst(Context& context, SemIR::InstId inst_id) -> void {
  if (!context.scope_stack().IsCleanupScope()) {
    return;
  }

  context.scope_stack().PushCleanupFor(inst_id);
}

auto IsActionCleanup(Context& context, SemIR::InstId cleanup_id) -> bool {
  return context.insts().Get(cleanup_id).kind().is_action();
}

// Adds a `DestroyTemporariesAction` for `action_ids`, which are in the order in
// which their temporaries are destroyed. `value_type_inst_id` is as in the
// action. Its location is `loc_id`, or that of the last action added if none.
static auto AddDestroyTemporariesAction(
    Context& context, llvm::ArrayRef<SemIR::InstId> action_ids,
    SemIR::TypeInstId value_type_inst_id, SemIR::LocId loc_id) -> void {
  if (!loc_id.has_value()) {
    loc_id = context.insts().GetLocIdForDesugaring(action_ids.front());
  }
  AddDependentActionSplice(
      context,
      SemIR::LocIdAndInst::RuntimeVerified(
          context.sem_ir(), loc_id,
          SemIR::DestroyTemporariesAction{
              .type_id = SemIR::InstType::TypeId,
              .actions_id = SemIR::AbsoluteInstBlockId(
                  context.inst_blocks().Add(action_ids)),
              .value_type_inst_id = value_type_inst_id}),
      context.types().GetTypeInstId(GetTupleType(context, {})));
}

auto GetCallCleanupIndex(Context& context, SemIR::InstId id)
    -> std::optional<int32_t> {
  if (auto index = context.cleanup_completion_indices().Lookup(id)) {
    return index.value();
  }
  if (auto temp = context.insts().TryGetAs<SemIR::Temporary>(id)) {
    id = temp->init_id;
  }

  // An outer call converts its arguments after checking all of them.
  // Look through no-op changes of type. A conversion that calls a function
  // completes at that call, so follow the result of the conversion.
  while (true) {
    auto inst = context.insts().Get(id);
    if (auto converted = inst.TryAs<SemIR::Converted>()) {
      id = converted->result_id;
    } else if (auto compatible = inst.TryAs<SemIR::AsCompatible>()) {
      id = compatible->source_id;
    } else if (auto update = inst.TryAs<SemIR::UpdateInit>()) {
      // A call that returns a `partial` class makes the object. The store of
      // its vtable pointer adds nothing that has to be destroyed.
      id = update->base_init_id;
    } else {
      // A C++ thunk can initialize the object through MarkInPlaceInit.
      if (inst.Is<SemIR::Call>() || inst.Is<SemIR::MarkInPlaceInit>()) {
        return context.insts().GetRawIndex(id);
      }
      return std::nullopt;
    }
  }
}

auto GetCleanupIndex(Context& context, SemIR::InstId id) -> int32_t {
  return GetCallCleanupIndex(context, id)
      .value_or(context.insts().GetRawIndex(id));
}

struct OrderedCleanup {
  SemIR::InstId id;
  int32_t index;
  bool is_call;
};

// Order a run of call results within one lifetime.
static auto OrderCalls(llvm::MutableArrayRef<OrderedCleanup> range) -> void {
  auto earlier = [](OrderedCleanup a, OrderedCleanup b) {
    return a.index < b.index;
  };
  if (!std::is_sorted(range.begin(), range.end(), earlier)) {
    llvm::stable_sort(range, earlier);
  }
}

// Take a snapshot before emitting any destructor calls. The live stack has to
// stay in registration order for rollback and the other edges of a branch.
static auto GetOrderedCleanups(Context& context,
                               ScopeStack::CleanupScopeDepth depth)
    -> llvm::SmallVector<OrderedCleanup> {
  auto ids = context.scope_stack().GetCleanupsSince(depth);
  llvm::SmallVector<OrderedCleanup> cleanups;
  cleanups.reserve(ids.size());
  for (auto id : ids) {
    auto index = GetCallCleanupIndex(context, id);
    cleanups.push_back({id, index.value_or(context.insts().GetRawIndex(id)),
                        index.has_value()});
  }
  if (cleanups.size() < 2) {
    return cleanups;
  }

  auto range = llvm::MutableArrayRef(cleanups);
  size_t begin = 0;
  for (auto end : context.scope_stack().GetCleanupRangeEnds(depth)) {
    for (size_t i = begin; i < end; ++i) {
      // Preserve registration order across locals, delayed actions and
      // aggregate initializers. An element conversion can construct an
      // object only in some specifics. The literal alone cannot tell us.
      if (!cleanups[i].is_call) {
        OrderCalls(range.slice(begin, i - begin));
        begin = i + 1;
      }
    }
    OrderCalls(range.slice(begin, end - begin));
    begin = end;
  }
  return cleanups;
}

auto GetCleanupsInOrder(Context& context, ScopeStack::CleanupScopeDepth depth)
    -> llvm::SmallVector<SemIR::InstId> {
  return llvm::map_to_vector(GetOrderedCleanups(context, depth),
                             [](const auto& cleanup) { return cleanup.id; });
}

auto SaveDelayedActionCleanups(Context& context,
                               ScopeStack::CleanupScopeDepth depth)
    -> SemIR::InstBlockId {
  auto ids = context.scope_stack().GetCleanupsSince(depth);
  if (ids.size() < 2) {
    return ids.empty() ? SemIR::InstBlockId::Empty
                       : context.inst_blocks().Add(ids);
  }

  // A call result may be registered after a later conversion. Order the
  // calls within this action while its lifetime boundaries are still known.
  auto cleanups = GetOrderedCleanups(context, depth);
  auto block_id = context.inst_blocks().AddUninitialized(cleanups.size());
  auto block = context.inst_blocks().GetMutable(block_id);
  for (auto [i, cleanup] : llvm::enumerate(cleanups)) {
    block[i] = cleanup.id;
  }
  return block_id;
}

// Read the saved address only on the path where the object is live. A test
// alone would not make a reference from one arm dominate its use here.
static auto DestroyConditionalObject(Context& context, SemIR::InstId object_id,
                                     Context::ConditionalCleanup cleanup)
    -> void {
  auto node_id = cleanup.node_id;
  auto load = [&](SemIR::InstId slot_id) {
    return AddInst<SemIR::AcquireValue>(
        context, node_id,
        {.type_id = context.insts().Get(slot_id).type_id(),
         .value_id = slot_id});
  };
  auto destroy_id =
      AddDominatedBlockAndBranchIf(context, node_id, load(cleanup.live_id));
  auto done_id = AddDominatedBlockAndBranch(context, node_id);
  auto& blocks = context.inst_block_stack();
  blocks.Pop();
  blocks.Push(destroy_id);
  context.region_stack().AddToRegion(destroy_id, node_id);

  auto pointer_id = load(cleanup.address_id);
  auto ref_id = AddInst<SemIR::Deref>(
      context, context.insts().GetLocIdForDesugaring(object_id),
      {.type_id = context.insts().Get(object_id).type_id(),
       .pointer_id = pointer_id});
  BuildSelfDestructCall(context, ref_id);
  AddInst<SemIR::Branch>(context, node_id, {.target_id = done_id});
  blocks.Pop();
  blocks.Push(done_id);
  context.region_stack().AddToRegion(done_id, node_id);
}

// Adds cleanups in reverse order of initialization. For delayed actions,
// emit `DestroyTemporariesAction`s with `value_type_inst_id` and, if given,
// the location `loc_id`.
static auto AddCleanupsFor(
    Context& context, llvm::ArrayRef<OrderedCleanup> cleanups,
    SemIR::TypeInstId value_type_inst_id = SemIR::TypeInstId::None,
    SemIR::LocId loc_id = SemIR::LocId::None) -> void {
  // The delayed actions met since the last instruction destroyed, in the order
  // in which their temporaries are destroyed. One `DestroyTemporariesAction`
  // destroys the temporaries of a run of actions.
  llvm::SmallVector<SemIR::InstId> action_ids;
  for (auto cleanup : llvm::reverse(cleanups)) {
    auto destroy_id = cleanup.id;
    if (IsActionCleanup(context, destroy_id)) {
      action_ids.push_back(destroy_id);
      continue;
    }
    if (!action_ids.empty()) {
      AddDestroyTemporariesAction(context, action_ids, value_type_inst_id,
                                  loc_id);
      action_ids.clear();
    }
    if (auto guard = context.conditional_cleanups().Lookup(destroy_id)) {
      if (IsCurrentPositionReachable(context)) {
        DestroyConditionalObject(context, destroy_id, guard.value());
      }
      continue;
    }
    // TODO: This does the `Destroy` lookup and call at every cleanup block.
    // Control flow can lead to the same variable being destroyed by multiple
    // cleanup blocks, so we'll want to avoid this in the future.
    BuildSelfDestructCall(context, destroy_id);
  }
  if (!action_ids.empty()) {
    AddDestroyTemporariesAction(context, action_ids, value_type_inst_id,
                                loc_id);
  }
}

// Adds cleanups for variables added after `depth`; see `AddCleanupsFor`.
static auto AddCleanups(Context& context, ScopeStack::CleanupScopeDepth depth)
    -> void {
  auto cleanups = GetOrderedCleanups(context, depth);
  AddCleanupsFor(context, cleanups);
}

// Adds instructions that destroy the given object. `node_id` is the location of
// the early return.
static auto DestroyPendingObject(Context& context, Parse::NodeId node_id,
                                 PendingObject object) -> void {
  auto done_block_id = SemIR::InstBlockId::None;
  if (object.lhs_id.has_value()) {
    auto is_part_id = AddInst<SemIR::InitIsPartOf>(
        context, node_id,
        {.type_id = GetSingletonType(context, SemIR::BoolType::TypeInstId),
         .init_id = object.init_id,
         .object_id = object.lhs_id});
    done_block_id = AddDominatedBlockAndBranchIf(context, node_id, is_part_id);
    auto destroy_block_id = AddDominatedBlockAndBranch(context, node_id);
    context.inst_block_stack().Pop();
    context.inst_block_stack().Push(destroy_block_id);
    context.region_stack().AddToRegion(destroy_block_id, node_id);
  }

  // Make a temporary for the object, which registers a cleanup, and destroy it.
  // Unlike `ConvertToValueOrRefExpr`, this makes one for a type that is passed
  // by copy.
  auto depth = context.scope_stack().cleanup_scope_depth();
  HandleAction<SemIR::ConvertToCategoryAction>(
      context, SemIR::LocId(object.init_id),
      context.types().GetTypeInstId(
          context.insts().Get(object.init_id).type_id()),
      {.type_id = SemIR::InstType::TypeId,
       .inst_id = object.init_id,
       .conversion_kind = SemIR::ConversionTargetKind::ValueOrRef});
  AddCleanups(context, depth);
  context.scope_stack().DiscardCleanupsSince(depth);

  if (done_block_id.has_value()) {
    AddInst<SemIR::Branch>(context, node_id, {.target_id = done_block_id});
    context.inst_block_stack().Pop();
    context.inst_block_stack().Push(done_block_id);
    context.region_stack().AddToRegion(done_block_id, node_id);
  }
}

// Returns whether a value of `type_id` is passed by copy, so that it does not
// refer into the temporaries of the expression that produced it.
static auto IsValuePassedByCopy(Context& context, SemIR::TypeId type_id)
    -> bool {
  // The value of a tuple or struct with one element is passed as that of the
  // element is, which can be by address.
  auto value_repr = SemIR::ValueRepr::ForType(
      context.sem_ir(), SemIR::GetPassedElementType(context.sem_ir(), type_id));
  return value_repr.kind == SemIR::ValueRepr::Copy ||
         value_repr.kind == SemIR::ValueRepr::None;
}

auto PerformAction(Context& context, SemIR::SpecificId specific_id,
                   SemIR::LocId loc_id, SemIR::DestroyTemporariesAction action)
    -> SemIR::InstId {
  auto unit_value = [&] {
    return context.constant_values().GetInstId(TryEvalInst(
        context, SemIR::TupleValue{.type_id = GetTupleType(context, {}),
                                   .elements_id = SemIR::InstBlockId::Empty}));
  };
  auto* records = context.delayed_action_cleanups();
  if (!records) {
    return unit_value();
  }
  llvm::SmallVector<SemIR::InstId> destroy_ids;
  for (auto action_id : context.inst_blocks().Get(action.actions_id)) {
    // An action that failed, or made nothing to destroy, has no record.
    auto cleanups = records->Lookup(action_id);
    if (!cleanups) {
      continue;
    }
    for (auto destroy_id :
         llvm::reverse(context.inst_blocks().Get(cleanups.value()))) {
      destroy_ids.push_back(destroy_id);
    }
  }
  if (destroy_ids.empty()) {
    return unit_value();
  }
  if (action.value_type_inst_id.has_value()) {
    auto type_const_id = SemIR::GetConstantValueInSpecific(
        context.sem_ir(), specific_id, action.value_type_inst_id);
    auto type_id = context.types().GetTypeIdForTypeConstantId(type_const_id);
    if (type_id != SemIR::ErrorInst::TypeId &&
        !IsValuePassedByCopy(context, type_id)) {
      // As for concrete code (`EndConditionalExprOperand`). The temporaries
      // are not destroyed.
      context.TODO(loc_id,
                   "destroying temporaries of a conditionally evaluated "
                   "operand whose value is not passed by copy");
      return unit_value();
    }
  }
  // There is no call for a temporary whose type has trivial destruction.
  auto result_id = SemIR::InstId::None;
  for (auto destroy_id : destroy_ids) {
    auto self_destruct_call = BuildSelfDestructCall(context, destroy_id);
    if (self_destruct_call.has_value()) {
      result_id = self_destruct_call;
    }
  }
  return result_id.has_value() ? result_id : unit_value();
}

auto AddAndDiscardTemporaryCleanups(Context& context) -> void {
  auto depth = context.scope_stack().ambient_cleanup_scope_depth();
  AddCleanups(context, depth);
  context.scope_stack().DiscardCleanupsSince(depth);
}

auto AddAndDiscardScopeCleanups(Context& context) -> void {
  auto depth = context.scope_stack().enclosing_cleanup_scope_depth();
  // When the end of the scope can't be reached, nothing is destroyed there, so
  // the destroy operations aren't looked up there either. Every path that
  // does leave the scope has cleanups of its own.
  if (context.inst_block_stack().is_current_block_reachable()) {
    AddCleanups(context, depth);
  }
  context.scope_stack().DiscardCleanupsSince(depth);
}

auto BeginConditionalExpr(Context& context, SemIR::InstBlockId split_id)
    -> void {
  if (context.scope_stack().IsInFunctionScope()) {
    context.conditional_exprs().push_back(
        {.split_id = split_id, .setup = {}, .cleanups = {}});
  }
}

auto FinishConditionalExpr(Context& context) -> void {
  if (!context.scope_stack().IsInFunctionScope()) {
    return;
  }
  auto frame = context.conditional_exprs().pop_back_val();
  if (!frame.setup.empty()) {
    // Each evaluation starts with all flags clear, including the flags for
    // nested operands that might not run at all. Keep the two branches
    // together at the end of the block.
    auto ids = llvm::to_vector(context.inst_blocks().Get(frame.split_id));
    CARBON_CHECK(ids.size() >= 2 &&
                 context.insts().Is<SemIR::BranchIf>(ids[ids.size() - 2]));
    ids.insert(ids.end() - 2, frame.setup.begin(), frame.setup.end());
    context.inst_blocks().ReplaceContents(frame.split_id, ids);
  }
  for (auto id : frame.cleanups) {
    context.scope_stack().PushCleanupFor(id);
  }
}

// A delayed action or captured region can run more than once. Its objects
// need their own flags for each execution. An eval function has no mutable
// runtime state.
static auto CanGuardCleanups(Context& context,
                             llvm::ArrayRef<OrderedCleanup> cleanups) -> bool {
  auto& frames = context.conditional_exprs();
  if (frames.empty() || cleanups.empty() ||
      !context.scope_stack().IsCleanupScope() ||
      context.region_stack().depth() != 1 ||
      !context.pack_expansion_stack().empty() ||
      context.delayed_action_depth() || !IsCurrentPositionReachable(context) ||
      GetCurrentFunctionForReturn(context).evaluation_mode !=
          SemIR::Function::EvaluationMode::None) {
    return false;
  }
  auto region = context.region_stack().PeekRegion();
  return llvm::is_contained(region, frames.front().split_id) &&
         llvm::is_contained(region, frames.back().split_id) &&
         llvm::none_of(cleanups, [&](OrderedCleanup cleanup) {
           return IsActionCleanup(context, cleanup.id);
         });
}

// Capture the address of the original object only once, in the block that
// completed its initialization. A surrounding arm can carry this same entry
// forward, but must not set its flag a second time.
static auto SaveConditionalCleanup(Context& context, Parse::NodeId node_id,
                                   SemIR::InstId object_id) -> void {
  auto& frames = context.conditional_exprs();
  auto& guards = context.conditional_cleanups();
  if (guards.Contains(object_id)) {
    frames.back().cleanups.push_back(object_id);
    return;
  }
  auto loc = context.insts().GetLocIdForDesugaring(object_id);
  auto type_id = context.insts().Get(object_id).type_id();
  auto trivial = HasTrivialDestruction(context, loc, type_id);
  if (!trivial || *trivial) {
    return;
  }

  auto bool_id = GetSingletonType(context, SemIR::BoolType::TypeInstId);
  auto ptr_id = GetPointerType(context, context.types().GetTypeInstId(type_id));
  // GetPointerType completes the pointer here. Its storage also needs a
  // complete type in each specific of a generic function.
  RequireCompleteType(context, ptr_id, loc, []() -> DiagnosticBuilder {
    CARBON_FATAL("A pointer type is always complete");
  });
  // These slots are internal to the checker. Do not look up assignment or
  // destruction on the pointer type.
  auto queue = [&](auto inst) {
    auto id = AddInstInNoBlock(context, loc, inst);
    frames.front().setup.push_back(id);
    return id;
  };
  auto live = queue(SemIR::TemporaryStorage{.type_id = bool_id});
  auto address = queue(SemIR::TemporaryStorage{.type_id = ptr_id});
  auto off = queue(
      SemIR::BoolLiteral{.type_id = bool_id, .value = SemIR::BoolValue::False});
  queue(SemIR::Assign{.lhs_id = live, .rhs_id = off});

  auto ptr = AddInst<SemIR::AddrOf>(
      context, loc, {.type_id = ptr_id, .lvalue_id = object_id});
  AddInst<SemIR::Assign>(context, loc, {.lhs_id = address, .rhs_id = ptr});
  auto on = AddInst<SemIR::BoolLiteral>(
      context, loc, {.type_id = bool_id, .value = SemIR::BoolValue::True});
  AddInst<SemIR::Assign>(context, loc, {.lhs_id = live, .rhs_id = on});
  guards.Insert(object_id, Context::ConditionalCleanup{.node_id = node_id,
                                                       .live_id = live,
                                                       .address_id = address});
  frames.back().cleanups.push_back(object_id);
}

auto BeginConditionalExprOperand(Context& context) -> void {
  if (!context.scope_stack().IsInFunctionScope()) {
    return;
  }
  // Start an owned scope at the current cleanup depth. The operand either
  // hands its cleanups to the surrounding expression or runs them here.
  // An unevaluated operand such as the argument of `typeof` tracks none.
  context.scope_stack().PushForSameRegion(
      context.scope_stack().IsCleanupScope()
          ? ScopeStack::CleanupScopeKind::Owned
          : ScopeStack::CleanupScopeKind::None);
}

auto EndConditionalExprOperand(Context& context, Parse::NodeId node_id,
                               SemIR::InstId value_id) -> bool {
  if (!context.scope_stack().IsInFunctionScope()) {
    return true;
  }
  auto depth = context.scope_stack().ambient_cleanup_scope_depth();
  auto cleanups = GetOrderedCleanups(context, depth);
  // TODO: A value leaving an `if` arm can refer to a temporary even when
  // passed by copy, for example a handle. Keep leaving delayed actions in
  // these arms of a pack expansion untracked until the full expression can
  // destroy their temporaries conditionally. The right operand of `and` and
  // `or` yields a bool, which never refers to a temporary.
  if (!context.pack_expansion_stack().empty()) {
    auto kind = context.parse_tree().node_kind(node_id);
    if (kind == Parse::NodeKind::IfExprThen ||
        kind == Parse::NodeKind::IfExprElse) {
      llvm::erase_if(cleanups, [&](OrderedCleanup cleanup) {
        return IsActionCleanup(context, cleanup.id);
      });
    }
  }
  // While a borrowed result can refer to local storage through a block
  // argument, retain the existing refusal. A function with an owning
  // return finishes initializing its result before running any cleanups.
  bool can_guard = CanGuardCleanups(context, cleanups);
  bool can_carry_reference = false;
  if (can_guard) {
    const auto& function = GetCurrentFunctionForReturn(context);
    if (!function.has_pending_deduced_return_type()) {
      auto form_id = function.GetDeclaredReturnForm(context.sem_ir());
      can_carry_reference =
          !form_id.has_value() || context.insts().Is<SemIR::InitForm>(form_id);
    }
  }
  auto value_type_inst_id = SemIR::TypeInstId::None;
  if (!can_carry_reference && !cleanups.empty() &&
      value_id != SemIR::ErrorInst::InstId) {
    auto value_type_id = context.insts().Get(value_id).type_id();
    if (!IsValuePassedByCopy(context, value_type_id)) {
      if (!llvm::all_of(cleanups, [&](OrderedCleanup cleanup) {
            return IsActionCleanup(context, cleanup.id);
          })) {
        // The scopes are left unbalanced: a `false` return ends checking of
        // this file before anything verifies them.
        return context.TODO(
            node_id,
            "destroying temporaries of a conditionally evaluated operand "
            "whose value is not passed by copy");
      }
      // The temporaries of delayed actions alone: whether the value is a copy
      // is decided again in the specific, where a template-dependent type is
      // known.
      value_type_inst_id = context.types().GetTypeInstId(value_type_id);
    }
  }
  if (can_guard) {
    for (auto cleanup : cleanups) {
      SaveConditionalCleanup(context, node_id, cleanup.id);
    }
  } else {
    AddCleanupsFor(context, cleanups, value_type_inst_id,
                   SemIR::LocId(node_id));
  }
  context.scope_stack().DiscardCleanupsSince(depth);
  context.scope_stack().Pop();
  return true;
}

auto EndReturningExprOperand(Context& context) -> void {
  CARBON_CHECK(!IsCurrentPositionReachable(context),
               "The block of the operand doesn't end in a `return`");
  context.scope_stack().DiscardCleanupsSince(
      context.scope_stack().ambient_cleanup_scope_depth());
  context.scope_stack().Pop();
}

// TODO: When we have multiple branches or returns in the same function, share
// cleanup instructions rather than duplicating them for each branch or return.
// We would do this by creating cleanup blocks that hold the relevant cleanups,
// and chaining between cleanup blocks to allow cleanup instruction reuse. We
// could either share cleanup blocks only if they end in the same instruction,
// or generate branches out of the cleanups to the chosen destination.
//
// For example:
//
//   fn F() {
//     var a: C;
//     if (...) {
//       // Cleanup block 1: destroy a, return
//       return;
//     }
//
//     var b: C;
//     if (...) {
//       // Cleanup block 2: destroy b, reuse cleanup block 1.
//       return;
//     }
//
//     DoSomethingMore();
//     // Cleanup block 3: reuse cleanup block 2.
//   }
auto AddBranchWithCleanups(Context& context, SemIR::LocId loc_id,
                           SemIR::InstBlockId target_id,
                           ScopeStack::CleanupScopeDepth depth) -> void {
  AddCleanups(context, depth);
  AddInst<SemIR::Branch>(context, loc_id, {.target_id = target_id});
}

auto AddAndDiscardPatternExprCleanups(Context& context) -> void {
  if (!context.scope_stack().IsCleanupScope()) {
    return;
  }
  auto is_in_region = [&](SemIR::InstId inst_id) {
    auto block_ids = context.region_stack().PeekRegion();
    return llvm::is_contained(
               context.inst_block_stack().PeekCurrentBlockContents(),
               inst_id) ||
           llvm::any_of(block_ids.drop_back(), [&](SemIR::InstBlockId id) {
             return llvm::is_contained(context.inst_blocks().Get(id), inst_id);
           });
  };
  // Other parts of the pattern can have cleanups too, such as a variable. They
  // are older, because a region is checked in one go.
  auto ambient_depth = context.scope_stack().ambient_cleanup_scope_depth();
  auto cleanups = context.scope_stack().GetCleanupsSince(ambient_depth);
  auto others = cleanups.size();
  while (others > 0 && is_in_region(cleanups[others - 1])) {
    --others;
  }
  ScopeStack::CleanupScopeDepth depth(ambient_depth.index + others);
  AddCleanups(context, depth);
  context.scope_stack().DiscardCleanupsSince(depth);
}

auto AddDominatedBlockAndBranchWithCleanups(Context& context,
                                            Parse::NodeId node_id,
                                            ScopeStack::CleanupScopeDepth depth)
    -> SemIR::InstBlockId {
  // Destroy instructions can't sit between a `BranchIf` and the branch after
  // it.
  if (!context.scope_stack().GetCleanupsSince(depth).empty()) {
    auto cleanup_block_id = AddDominatedBlockAndBranch(context, node_id);
    context.inst_block_stack().Pop();
    context.inst_block_stack().Push(cleanup_block_id);
    context.region_stack().AddToRegion(cleanup_block_id, node_id);
    AddCleanups(context, depth);
  }
  return AddDominatedBlockAndBranch(context, node_id);
}

auto AddEarlyReturnCleanups(Context& context, SemIR::LocId loc_id,
                            const EarlyReturn& early_return, bool before_result)
    -> void {
  auto is_excluded = [&](SemIR::InstId inst_id) {
    int32_t index = GetCleanupIndex(context, inst_id);
    return before_result != (index >= early_return.first_part_index &&
                             index <= early_return.last_index);
  };

  auto cleanup_storage = GetOrderedCleanups(
      context, context.scope_stack().function_cleanup_scope_depth());
  llvm::erase_if(cleanup_storage,
                 [&](OrderedCleanup c) { return is_excluded(c.id); });
  // A variable whose initializer holds the early return is not complete. Those
  // of its parts that are initialized are pending objects.
  for (auto var : context.full_pattern_stack().PeekUninitializedVars()) {
    llvm::erase_if(cleanup_storage,
                   [&](OrderedCleanup c) { return c.id == var.storage_id; });
  }
  // `return var` gives the object of the `returned var` to the caller. If that
  // is passed by copy, it has storage of its own here. All of the storage is
  // left out, because `return var` returns the whole declared object.
  //
  // TODO: The variable cannot be a part of a pattern by the design, but that is
  // not diagnosed yet.
  if (auto returned_var = context.insts().TryGetAsIfValid<SemIR::AnyBinding>(
          context.scope_stack().GetReturnedVar())) {
    auto storage_id = returned_var->value_id;
    while (auto access =
               context.insts().TryGetAsIfValid<SemIR::AnyAggregateAccess>(
                   storage_id)) {
      storage_id = access->aggregate_id;
    }
    // Its cleanup is the storage itself, or a reference to the return slot
    // that is located at the declaration (`GetOrAddVarStorage`).
    llvm::erase_if(cleanup_storage, [&](OrderedCleanup cleanup) {
      if (cleanup.id == storage_id) {
        return true;
      }
      auto ref = context.insts().TryGetAsIfValid<SemIR::NameRef>(cleanup.id);
      return ref && ref->value_id == storage_id;
    });
  }
  // An object is destroyed before those that were made before it.
  llvm::ArrayRef<OrderedCleanup> cleanups = cleanup_storage;
  for (auto object : llvm::reverse(early_return.pending)) {
    if (is_excluded(object.init_id)) {
      continue;
    }
    size_t num_before = cleanups.size();
    auto index = GetCleanupIndex(context, object.init_id);
    while (num_before > 0 && cleanups[num_before - 1].index > index) {
      --num_before;
    }
    AddCleanupsFor(context, cleanups.drop_front(num_before));
    cleanups = cleanups.take_front(num_before);
    DestroyPendingObject(context, loc_id.node_id(), object);
  }
  AddCleanupsFor(context, cleanups);
}

auto AddReturnInstWithCleanups(Context& context,
                               SemIR::LocIdAndInst loc_id_and_inst,
                               const EarlyReturn& early_return)
    -> SemIR::InstId {
  AddEarlyReturnCleanups(context, loc_id_and_inst.loc_id, early_return,
                         /*before_result=*/false);
  return AddInst(context, loc_id_and_inst);
}

}  // namespace Carbon::Check
