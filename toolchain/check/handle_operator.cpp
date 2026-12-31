// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/action.h"
#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pending_block.h"
#include "toolchain/check/pointer_dereference.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/parse/typed_nodes.h"
#include "toolchain/sem_ir/expr_info.h"

namespace Carbon::Check {

// Common logic for unary operator handlers.
static auto HandleUnaryOperator(Context& context, Parse::AnyExprId expr_node_id,
                                CoreIdentifier interface_name) -> bool {
  auto operand_id = context.node_stack().PopExpr();
  auto result_id = BuildUnaryOperator(
      context, expr_node_id, {.interface_name = interface_name}, operand_id);
  context.node_stack().Push(expr_node_id, result_id);
  return true;
}

// Common logic for binary operator handlers.
// For a comparison of a tuple or struct with a tuple or struct literal of
// another type, such as `p == (0, 0)` for a `p: (i32, i32)`, converts the
// literal to the type of the other operand when it converts implicitly. The
// literal's elements, such as integer literals, are then converted where they
// are still constants, and the comparison uses the impl for the other
// operand's type. The result is the same as comparing element by element.
static auto ConvertLiteralOperandForComparison(Context& context,
                                               SemIR::LocId loc_id,
                                               SemIR::InstId& lhs_id,
                                               SemIR::InstId& rhs_id) -> void {
  auto is_aggregate_literal = [&](SemIR::InstId id) {
    return context.insts().IsOneOf<SemIR::TupleLiteral, SemIR::StructLiteral>(
        id);
  };
  auto lhs_type_id = context.insts().Get(lhs_id).type_id();
  auto rhs_type_id = context.insts().Get(rhs_id).type_id();
  if (lhs_type_id == rhs_type_id ||
      is_aggregate_literal(lhs_id) == is_aggregate_literal(rhs_id)) {
    return;
  }
  auto& literal_id = is_aggregate_literal(lhs_id) ? lhs_id : rhs_id;
  auto other_type_id = is_aggregate_literal(lhs_id) ? rhs_type_id : lhs_type_id;
  if (!context.types().IsOneOf<SemIR::TupleType, SemIR::StructType>(
          other_type_id)) {
    return;
  }
  auto converted_id =
      TryConvertToValueOfType(context, loc_id, literal_id, other_type_id);
  if (converted_id != SemIR::ErrorInst::InstId) {
    literal_id = converted_id;
  }
}

static auto HandleBinaryOperator(Context& context,
                                 Parse::AnyExprId expr_node_id,
                                 CoreIdentifier interface_name,
                                 CoreIdentifier op_name = CoreIdentifier::Op)
    -> bool {
  auto rhs_id = context.node_stack().PopExpr();
  auto lhs_id = context.node_stack().PopExpr();
  if (interface_name == CoreIdentifier::EqWith ||
      interface_name == CoreIdentifier::OrderedWith) {
    ConvertLiteralOperandForComparison(context, expr_node_id, lhs_id, rhs_id);
  }
  // All the `*With` binary operator interfaces take a single argument that is
  // the type of the RHS operand. `as` has different rules and we don't call
  // this function for it.
  SemIR::InstId args[] = {
      context.types().GetTypeInstId(context.insts().Get(rhs_id).type_id())};
  auto result_id = BuildBinaryOperator(context, expr_node_id,
                                       {.interface_name = interface_name,
                                        .interface_args_ref = args,
                                        .op_name = op_name},
                                       lhs_id, rhs_id);
  context.node_stack().Push(expr_node_id, result_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::InfixOperatorAmpId node_id)
    -> bool {
  // TODO: Facet type intersection may need to be handled directly.
  return HandleBinaryOperator(context, node_id, CoreIdentifier::BitAndWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorAmpEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id,
                              CoreIdentifier::BitAndAssignWith);
}

auto HandleParseNode(Context& context, Parse::UnsafeModifierId node_id)
    -> bool {
  auto [rhs_node, rhs_id] = context.node_stack().PopExprWithNodeId();
  context.node_stack().Push(node_id, rhs_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::InfixOperatorAsId node_id)
    -> bool {
  auto [rhs_node, rhs_id] = context.node_stack().PopExprWithNodeId();
  auto [lhs_node, lhs_id] = context.node_stack().PopExprWithNodeId();

  bool unsafe = context.parse_tree().node_kind(lhs_node) ==
                Parse::NodeKind::UnsafeModifier;

  auto rhs_type_id = ExprAsType(context, rhs_node, rhs_id).type_id;
  context.node_stack().Push(
      node_id,
      ConvertForExplicitAs(context, node_id, lhs_id, rhs_type_id, unsafe));
  return true;
}

auto HandleParseNode(Context& context, Parse::InfixOperatorCaretId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::BitXorWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorCaretEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id,
                              CoreIdentifier::BitXorAssignWith);
}

// C++ has no `partial`: an object whose type is `partial` for an imported C++
// class was constructed by C++, so it is complete, and it is assigned as an
// object of the class. Returns the type without `partial` for such a type, and
// `type_id` for any other.
static auto GetCppAssignmentType(Context& context, SemIR::TypeId type_id)
    -> SemIR::TypeId {
  auto [unqual_type_id, quals] =
      context.types().GetUnqualifiedTypeAndQualifiers(type_id);
  if (!quals.HasAnyOf(SemIR::TypeQualifiers::Partial) ||
      !IsImportedCppRecord(context, unqual_type_id)) {
    return type_id;
  }
  quals.Remove(SemIR::TypeQualifiers::Partial);
  return GetQualifiedType(context, unqual_type_id, quals);
}

// Returns whether the simple assignment `lhs_id = rhs_id` is performed by
// `Core.AssignWith`. Per the assignment design (docs/design/assignment.md,
// "Simple assignment"), `x = y` with `y: U` is `x.(Core.AssignWith(U).Op)(y)`,
// and it is for a live object of a type that implements that interface.
// Removing a layer of MaybeUnformed initializes storage. There is no object
// on which to call either an assignment operator or a destructor.
//
// An assignment to an imported C++ class, struct or union is performed that way
// too: `BuildBinaryOperator` calls the `operator=` that C++ overload resolution
// selects for the operands as written. The probe is not asked for such a type,
// so that `operator=` is selected for the operands as written and a temporary
// right operand is move-assigned. Impl lookup also finds a `Core.AssignWith`
// impl for such a type, which models the right operand as a value; that is the
// impl a generic constrained by `Core.Assign` or `Core.AssignWith(U)` uses.
// When C++ has no viable candidate for the operands as written,
// `BuildBinaryOperator` looks up `Core.AssignWith`, and impl lookup selects
// that C++ impl ahead of a Carbon impl. So an `operator=` that C++ selects only
// for a value, such as one taking `const U&&`, is called for a right operand
// that is a reference expression, and a deleted, inaccessible or ambiguous
// selection for a value is diagnosed. C++ lookup needs concrete types, so an
// assignment in which the type of either operand is symbolic is left to the
// probe. A C++ enum is not such a type: the C++ candidates for its assignment
// are built-in ones, which the operator import does not build for `=`, and it
// is assigned directly.
// TODO: A generic constrained by `Core.AssignWith` already calls `operator=`.
// Decide an assignment in an unconstrained generic, in which the type of an
// operand is symbolic, when the generic is given its types, so that one to a
// C++ class calls its `operator=` too.
//
// An assignment with a template-dependent operand is decided when the
// template is instantiated; see `AddAssignAction`.
// TODO: An assignment that is handled directly pays one impl lookup that finds
// nothing, which is not cached and leaves one unreferenced instruction. Measure
// it, and cache or poison a failed lookup if it shows.
static auto IsAssignedWithInterface(Context& context, SemIR::LocId loc_id,
                                    SemIR::InstId lhs_id, SemIR::InstId rhs_id)
    -> bool {
  auto lhs_type_id = context.insts().Get(lhs_id).type_id();
  auto rhs_type_id = context.insts().Get(rhs_id).type_id();
  if (lhs_type_id == SemIR::ErrorInst::TypeId ||
      rhs_type_id == SemIR::ErrorInst::TypeId ||
      IsRawStorage(context, lhs_id)) {
    return false;
  }
  if (!lhs_type_id.is_symbolic() && !rhs_type_id.is_symbolic() &&
      IsImportedCppRecord(context,
                          GetCppAssignmentType(context, lhs_type_id))) {
    return true;
  }
  return ProbeBinaryOperatorImpl(context, loc_id, CoreIdentifier::AssignWith,
                                 lhs_type_id,
                                 rhs_type_id) == OperatorImplProbe::Found;
}

// Returns whether the left operand of a simple assignment is assignable, and
// diagnoses it at `lhs_loc_id` if not. A left operand of dependent category is
// checked again in each specific.
static auto CheckAssignable(Context& context, SemIR::LocId lhs_loc_id,
                            SemIR::InstId lhs_id) -> bool {
  auto lhs_type_id = context.insts().Get(lhs_id).type_id();
  auto lhs_quals =
      context.types().GetUnqualifiedTypeAndQualifiers(lhs_type_id).second;
  auto lhs_cat = SemIR::GetExprCategory(context.sem_ir(), lhs_id);
  if ((lhs_cat != SemIR::ExprCategory::Dependent &&
       lhs_cat != SemIR::ExprCategory::DurableRef &&
       lhs_cat != SemIR::ExprCategory::Error) ||
      lhs_quals.HasAnyOf(SemIR::TypeQualifiers::Const)) {
    CARBON_DIAGNOSTIC(AssignmentToNonAssignable, Error,
                      "expression is not assignable");
    context.emitter().Emit(lhs_loc_id, AssignmentToNonAssignable);
    return false;
  }
  return true;
}

// Builds the call that performs `lhs_id = rhs_id` through `Core.AssignWith`,
// or a C++ `operator=`.
static auto BuildAssignWithCall(Context& context, SemIR::LocId loc_id,
                                SemIR::InstId lhs_id, SemIR::InstId rhs_id)
    -> SemIR::InstId {
  auto lhs_type_id = context.insts().Get(lhs_id).type_id();
  auto rhs_type_id = context.insts().Get(rhs_id).type_id();
  auto cpp_lhs_type_id = GetCppAssignmentType(context, lhs_type_id);
  auto cpp_rhs_type_id = GetCppAssignmentType(context, rhs_type_id);
  bool is_partial =
      cpp_lhs_type_id != lhs_type_id || cpp_rhs_type_id != rhs_type_id;
  // An `impl` that names the `partial` type is called with it.
  if (is_partial &&
      (IsImportedCppRecord(context, lhs_type_id) ||
       ProbeBinaryOperatorImpl(context, loc_id, CoreIdentifier::AssignWith,
                               lhs_type_id,
                               rhs_type_id) != OperatorImplProbe::Found)) {
    auto convert = [&](SemIR::InstId operand_id, SemIR::TypeId type_id) {
      return context.insts().Get(operand_id).type_id() == type_id
                 ? operand_id
                 : Convert(context, loc_id, operand_id,
                           {.kind = ConversionTarget::Kind::ExplicitUnsafeAs,
                            .type_id = type_id});
    };
    lhs_id = convert(lhs_id, cpp_lhs_type_id);
    if (lhs_id == SemIR::ErrorInst::InstId) {
      return lhs_id;
    }
    rhs_id = convert(rhs_id, cpp_rhs_type_id);
  }
  SemIR::InstId args[] = {
      context.types().GetTypeInstId(context.insts().Get(rhs_id).type_id())};
  return BuildBinaryOperator(context, loc_id,
                             {.interface_name = CoreIdentifier::AssignWith,
                              .interface_args_ref = args},
                             lhs_id, rhs_id);
}

// Returns whether how `lhs_id = rhs_id` is performed, and whether it is valid,
// is known only when the template is instantiated: the left operand has
// dependent category, or the type of an operand is template-dependent.
static auto IsAssignmentTemplateDependent(Context& context,
                                          SemIR::InstId lhs_id,
                                          SemIR::InstId rhs_id) -> bool {
  auto lhs_type_id = context.insts().Get(lhs_id).type_id();
  auto rhs_type_id = context.insts().Get(rhs_id).type_id();
  auto lhs_cat = SemIR::GetExprCategory(context.sem_ir(), lhs_id);
  if (lhs_cat == SemIR::ExprCategory::Error ||
      lhs_type_id == SemIR::ErrorInst::TypeId ||
      rhs_type_id == SemIR::ErrorInst::TypeId) {
    return false;
  }
  return lhs_cat == SemIR::ExprCategory::Dependent ||
         OperandDependence(context.sem_ir(), lhs_type_id) ==
             SemIR::ConstantDependence::Template ||
         OperandDependence(context.sem_ir(), rhs_type_id) ==
             SemIR::ConstantDependence::Template;
}

// Adds an `AssignAction` that performs `lhs_id = rhs_id` in each specific, as
// concrete code performs it for the specific's operands, and returns its
// result.
static auto AddAssignAction(Context& context, SemIR::LocId loc_id,
                            SemIR::InstId lhs_id, SemIR::InstId rhs_id)
    -> SemIR::InstId {
  auto action_id = AddDependentActionInst<SemIR::AssignAction>(
      context, loc_id,
      {.type_id = SemIR::InstType::TypeId, .lhs_id = lhs_id, .rhs_id = rhs_id});
  if (action_id == SemIR::ErrorInst::InstId) {
    return action_id;
  }
  // The result is the call of `operator=` or `Op`, or the left operand, so its
  // type is known only in the specific. The action is not registered for a
  // `DestroyTemporariesAction` (`AddActionCleanupIfInFunctionBody`): it
  // destroys its own temporaries at the end of the assignment, in a scope that
  // it pushes inside the one that `BeginPerformDelayedAction` pushes, so it
  // would leave nothing to record.
  return AddSpliceInst(context, action_id, SemIR::TypeInstId::None);
}

// Where an assignment to an object of `type_id` destroys the old value of the
// left operand: after the right operand is evaluated and while the old value is
// still there.
enum class DestroyOldValue : int8_t {
  // The definition does not prove that the object can be transferred, or the
  // right operand initializes the left operand in place.
  Never,
  // Before the `Assign`, for a by-copy initializer or an empty value.
  BeforeAssign,
  // Before the `FinishAssign`, which moves the object from a temporary.
  BeforeFinishAssign,
};

// Returns whether `type_id` is known to implement `Core.Movable`: a completed
// value of it can be transferred into the place of a live object
// (docs/design/moves.md). For a symbolic type, that is known for each specific.
static auto IsMovable(Context& context, SemIR::LocId loc_id,
                      SemIR::TypeId type_id) -> bool {
  if (!TryLookupNameInCore(context, loc_id, CoreIdentifier::MovableImpl)
           .has_value()) {
    return false;
  }
  auto interface_id =
      GetCoreInterfaceId(context, loc_id, CoreIdentifier::MovableImpl);
  if (!interface_id.has_value()) {
    return false;
  }
  auto witnesses_id = LookupImplWitness(
      context, loc_id, context.types().GetConstantId(type_id),
      GetInterfaceType(context, interface_id, SemIR::SpecificId::None)
          .AsConstantId(),
      /*diagnose=*/false);
  return witnesses_id.has_value() && !witnesses_id.has_error_value();
}

// Returns where an assignment to an object of `type_id` destroys the old value.
// This is called after the right operand is converted, so the type is complete
// if it can be.
static auto GetDestroyOldValue(Context& context, SemIR::LocId loc_id,
                               SemIR::TypeId type_id) -> DestroyOldValue {
  // A symbolic type can already have a fixed layout, for example a class
  // containing a T*. An unknown layout cannot tell us how the object moves.
  // `AssignDirectly` handles a type whose constraints do.
  // TODO: Diagnose a type that is not known to be movable, once C++ objects
  // that a constructor has to move and `Core.Optional` can be. Until then the
  // old value is not destroyed.
  if (!context.types().GetCompleteTypeInfo(type_id).object_layout.has_value()) {
    return DestroyOldValue::Never;
  }
  auto kind = SemIR::InitRepr::ForType(context.sem_ir(), type_id).kind;
  // An empty adapter can have a destructor even though it has no value
  // bytes. Without the prelude there is no such impl to call.
  if (kind == SemIR::InitRepr::None &&
      !TryLookupNameInCore(context, loc_id, CoreIdentifier::TrivialDestroyImpl)
           .has_value()) {
    return DestroyOldValue::Never;
  }
  if (kind == SemIR::InitRepr::ByCopy || kind == SemIR::InitRepr::None) {
    return DestroyOldValue::BeforeAssign;
  }
  if (SemIR::IsAssignedThroughTemporary(context.sem_ir(), type_id)) {
    return DestroyOldValue::BeforeFinishAssign;
  }
  return DestroyOldValue::Never;
}

// Performs the simple assignment `lhs_id = rhs_id` directly, and returns the
// left operand, which is the result of the assignment, or `ErrorInst` if the
// right operand can't initialize it. `lhs_block` holds the pending instructions
// that compute `lhs_id`, if any.
//
// The evaluation of the right operand can read the object that is assigned to:
// in an element of a literal, as in `t = (t.1, t.0)`, in a parameter that a
// call passes by address, or through a pointer. So a right operand that might
// be initialized in place initializes an `AssignStorage`, not the left operand.
static auto AssignDirectly(Context& context, SemIR::LocId loc_id,
                           SemIR::InstId lhs_id, SemIR::InstId rhs_id,
                           PendingBlock&& lhs_block) -> SemIR::InstId {
  auto type_id = context.insts().Get(lhs_id).type_id();
  // The type can still be incomplete here, as in `*p = (x, y)`: the
  // initialization completes it.
  auto init_repr = SemIR::InitRepr::ForType(context.sem_ir(), type_id);
  bool needs_storage = init_repr.MightBeInPlace() ||
                       init_repr.kind == SemIR::InitRepr::Incomplete;
  bool is_raw = IsRawStorage(context, lhs_id);
  // The constructor of a C++ object is chosen here, so how such an object moves
  // can't be left to lowering, as for an `AssignStorage`.
  bool moves_parts = !is_raw && IsMovedByParts(context, loc_id, type_id);
  // How an object of a dependent layout moves is known in each specific, so the
  // witness of its constraint has to do it.
  bool moves_by_witness =
      !is_raw && !moves_parts &&
      context.types().GetConstantId(type_id).is_symbolic() &&
      TryToCompleteType(context, type_id, loc_id) &&
      !context.types().GetCompleteTypeInfo(type_id).object_layout.has_value() &&
      IsMovable(context, loc_id, type_id);
  auto storage_id = lhs_id;
  if (moves_parts || moves_by_witness) {
    storage_id = lhs_block.AddInst<SemIR::TemporaryStorage>(
        loc_id, {.type_id = type_id});
  } else if (needs_storage) {
    storage_id = lhs_block.AddInst<SemIR::AssignStorage>(
        loc_id, {.type_id = type_id, .lhs_id = lhs_id});
  }
  auto init = Initialize(context, loc_id,
                         // Disable broken lint: its "fix" doesn't compile.
                         // NOLINTNEXTLINE(performance-move-const-arg)
                         std::move(storage_id), std::move(lhs_block), rhs_id);
  if (init.init_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  if (moves_parts) {
    AddInst<SemIR::Assign>(context, loc_id,
                           {.lhs_id = init.storage_id, .rhs_id = init.init_id});
    BuildSelfDestructCall(context, lhs_id);
    MoveObjectByParts(context, loc_id, lhs_id, init.storage_id);
    return lhs_id;
  }
  if (moves_by_witness) {
    AddInst<SemIR::Assign>(context, loc_id,
                           {.lhs_id = init.storage_id, .rhs_id = init.init_id});
    BuildSelfDestructCall(context, lhs_id);
    PerformCall(
        context, loc_id,
        LookupNameInCore(context, loc_id, CoreIdentifier::MoveIntoPlace),
        {init.storage_id, lhs_id}, /*is_desugared=*/true);
    return lhs_id;
  }
  // The old value of the left operand is destroyed after the right operand is
  // evaluated and before the new value is stored (docs/design/assignment.md).
  // If the right operand initialized the left operand in place, the old value
  // is gone already.
  // TODO: Handle the moves that `IsMovedByParts` doesn't. Before every
  // dependent layout is handled, `Core.Buf(T).Make` has to initialize its
  // elements rather than assign to uninitialized memory.
  // The initializing representation is decided now: the type can have been
  // incomplete when `needs_storage` was computed.
  auto destroy = is_raw ? DestroyOldValue::Never
                        : GetDestroyOldValue(context, loc_id, type_id);
  if (destroy == DestroyOldValue::BeforeAssign) {
    BuildSelfDestructCall(context, lhs_id);
  }
  AddInst<SemIR::Assign>(context, loc_id,
                         {.lhs_id = init.storage_id, .rhs_id = init.init_id});
  if (!needs_storage) {
    return init.storage_id;
  }
  if (destroy == DestroyOldValue::BeforeFinishAssign) {
    BuildSelfDestructCall(context, lhs_id);
  }
  AddInst<SemIR::FinishAssign>(
      context, loc_id, {.lhs_id = lhs_id, .storage_id = init.storage_id});
  return lhs_id;
}

auto PerformAction(Context& context, SemIR::SpecificId specific_id,
                   SemIR::LocId loc_id, SemIR::AssignAction action)
    -> SemIR::InstId {
  // The right operand is evaluated before this action. When its storage is
  // made in this specific, the left operand must be placed where that storage
  // is, so it is referred to from a pending block.
  // A temporary made here, such as a right operand materialized for a call, is
  // destroyed at the end of the assignment, as it is at the end of the
  // full-expression in concrete code. This scope keeps those cleanups out of
  // any scope that is open while the specific is formed.
  context.scope_stack().PushForSameRegion(ScopeStack::CleanupScopeKind::Owned);
  PendingBlock lhs_block(&context);
  auto lhs_id =
      AddSpecificInstToPendingBlock(lhs_block, action.lhs_id, specific_id);
  auto rhs_id = AddSpecificInst(context, action.rhs_id, specific_id);

  auto result_id = SemIR::ErrorInst::InstId;
  if (!CheckAssignable(context, SemIR::LocId(action.lhs_id), lhs_id)) {
    lhs_block.InsertHere();
  } else if (SemIR::GetExprCategory(context.sem_ir(), lhs_id) ==
                 SemIR::ExprCategory::DurableRef &&
             IsAssignedWithInterface(context, loc_id, lhs_id, rhs_id)) {
    lhs_block.InsertHere();
    result_id = BuildAssignWithCall(context, loc_id, lhs_id, rhs_id);
  } else {
    result_id =
        AssignDirectly(context, loc_id, lhs_id, rhs_id, std::move(lhs_block));
  }
  AddAndDiscardTemporaryCleanups(context);
  context.scope_stack().Pop();
  return result_id;
}

auto HandleParseNode(Context& context, Parse::InfixOperatorEqualId node_id)
    -> bool {
  auto [rhs_node, rhs_id] = context.node_stack().PopExprWithNodeId();
  auto [lhs_node, lhs_id] = context.node_stack().PopExprWithNodeId();
  if (!CheckAssignable(context, lhs_node, lhs_id)) {
    // The left operand was diagnosed, so the assignment is not checked
    // further. The right operand is left unconverted, as in the template
    // path.
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  if (IsAssignmentTemplateDependent(context, lhs_id, rhs_id)) {
    context.node_stack().Push(
        node_id, AddAssignAction(context, node_id, lhs_id, rhs_id));
    return true;
  }
  if (SemIR::GetExprCategory(context.sem_ir(), lhs_id) ==
          SemIR::ExprCategory::DurableRef &&
      IsAssignedWithInterface(context, node_id, lhs_id, rhs_id)) {
    context.node_stack().Push(
        node_id, BuildAssignWithCall(context, node_id, lhs_id, rhs_id));
    return true;
  }
  // TODO: Use the assignment interface for every assignment, as the design
  // describes. Until then, a type that is not an imported C++ class, struct or
  // union and has no `Core.AssignWith` impl for the right-hand type is
  // assigned directly. That includes tuples, structs, classes without an impl,
  // and a right operand that only a conversion built into the compiler
  // accepts.
  AssignDirectly(context, node_id, lhs_id, rhs_id, PendingBlock(&context));
  // We model assignment as an expression, so we need to push a value for
  // it, even though it doesn't produce a value.
  // TODO: Consider changing our parse tree to model assignment as a
  // different kind of statement than an expression statement.
  context.node_stack().Push(node_id, lhs_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::InfixOperatorEqualEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::EqWith,
                              CoreIdentifier::Equal);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorExclaimEqualId node_id) -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::EqWith,
                              CoreIdentifier::NotEqual);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorGreaterId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::OrderedWith,
                              CoreIdentifier::Greater);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorGreaterEqualId node_id) -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::OrderedWith,
                              CoreIdentifier::GreaterOrEquivalent);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorGreaterGreaterId node_id) -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::RightShiftWith);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorGreaterGreaterEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id,
                              CoreIdentifier::RightShiftAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorLessId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::OrderedWith,
                              CoreIdentifier::Less);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorLessEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::OrderedWith,
                              CoreIdentifier::LessOrEquivalent);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorLessEqualGreaterId node_id) -> bool {
  return context.TODO(node_id, "remove <=> operator that is not in the design");
}

auto HandleParseNode(Context& context, Parse::InfixOperatorLessLessId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::LeftShiftWith);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorLessLessEqualId node_id) -> bool {
  return HandleBinaryOperator(context, node_id,
                              CoreIdentifier::LeftShiftAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorMinusId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::SubWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorMinusEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::SubAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorPercentId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::ModWith);
}

auto HandleParseNode(Context& context,
                     Parse::InfixOperatorPercentEqualId node_id) -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::ModAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorPipeId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::BitOrWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorPipeEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id,
                              CoreIdentifier::BitOrAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorPlusId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::AddWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorPlusEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::AddAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorSlashId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::DivWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorSlashEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::DivAssignWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorStarId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::MulWith);
}

auto HandleParseNode(Context& context, Parse::InfixOperatorStarEqualId node_id)
    -> bool {
  return HandleBinaryOperator(context, node_id, CoreIdentifier::MulAssignWith);
}

// The `PostfixOperatorQuestion` handler — the `Core.Try` desugar — lives in
// handle_question.cpp.

auto HandleParseNode(Context& context, Parse::PostfixOperatorStarId node_id)
    -> bool {
  auto value_id = context.node_stack().PopExpr();
  auto inner_type = ExprAsType(context, node_id, value_id);
  AddInstAndPush<SemIR::PointerType>(
      context, node_id,
      {.type_id = SemIR::TypeType::TypeId, .pointee_id = inner_type.inst_id});
  return true;
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::AddrOfAction action) -> SemIR::InstId {
  auto value_id = action.lvalue_id;
  // Only durable reference expressions can have their address taken.
  switch (SemIR::GetExprCategory(context.sem_ir(), value_id)) {
    case SemIR::ExprCategory::DurableRef:
    case SemIR::ExprCategory::Error:
      break;
    default:
      // TODO: If this is a dependent action the `loc_id` provided is not
      // associated with a parse tree `node_id` and so we can't extract the
      // token location for the `&` operator, which is the normal location to
      // issue the error. Therefore deferred types will have the error in the
      // less ideal location of the non-addressable expression. Repair to make
      // these locations consistent.
      CARBON_DIAGNOSTIC(AddrOfNonRef, Error,
                        "cannot take the address of non-reference expression");
      auto diag_loc_id = loc_id.kind() == SemIR::LocId::Kind::NodeId
                             ? LocIdForDiagnostics::TokenOnly(loc_id.node_id())
                             : LocIdForDiagnostics(loc_id);
      context.emitter()
          .Build(diag_loc_id, AddrOfNonRef)
          .ExtraRange(value_id)
          .Emit();
      value_id = SemIR::ErrorInst::InstId;
      break;
  }

  // TODO: Preserve spelling of type of operand where possible.
  auto type_id = context.insts().Get(value_id).type_id();
  auto type_inst_id = context.types().GetTypeInstId(type_id);
  return AddInst<SemIR::AddrOf>(
      context, loc_id,
      SemIR::AddrOf{.type_id = GetPointerType(context, type_inst_id),
                    .lvalue_id = value_id});
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorAmpId node_id)
    -> bool {
  auto value_id = context.node_stack().PopExpr();
  auto loc_id = SemIR::LocId(node_id);

  // Determine the expected type of the AddrOf instruction.
  auto type_id = context.insts().Get(value_id).type_id();
  auto type_inst_id = context.types().GetTypeInstId(type_id);
  auto expected_type_id = GetPointerType(context, type_inst_id);

  // If the value is still symbolic, defer checking until monomorphization.
  auto inst_id = HandleAction<SemIR::AddrOfAction>(
      context, loc_id, context.types().GetTypeInstId(expected_type_id),
      {.type_id = SemIR::InstType::TypeId, .lvalue_id = value_id});
  context.node_stack().Push(node_id, inst_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorCaretId node_id)
    -> bool {
  return HandleUnaryOperator(context, node_id, CoreIdentifier::BitComplement);
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorConstId node_id)
    -> bool {
  auto value_id = context.node_stack().PopExpr();

  // `const (const T)` is probably not what the developer intended.
  // TODO: Detect `const (const T)*` and suggest moving the `*` inside the
  // parentheses.
  if (context.insts().Get(value_id).kind() == SemIR::ConstType::Kind) {
    CARBON_DIAGNOSTIC(RepeatedConst, Warning,
                      "`const` applied repeatedly to the same type has no "
                      "additional effect");
    context.emitter().Emit(node_id, RepeatedConst);
  }
  auto inner_type = ExprAsType(context, node_id, value_id);
  AddInstAndPush<SemIR::ConstType>(
      context, node_id,
      {.type_id = SemIR::TypeType::TypeId, .inner_id = inner_type.inst_id});
  return true;
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorMinusId node_id)
    -> bool {
  return HandleUnaryOperator(context, node_id, CoreIdentifier::Negate);
}

auto HandleParseNode(Context& context,
                     Parse::PrefixOperatorMinusMinusId node_id) -> bool {
  return HandleUnaryOperator(context, node_id, CoreIdentifier::Dec);
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorNotId node_id)
    -> bool {
  auto value_id = context.node_stack().PopExpr();
  value_id = ConvertToBoolValue(context, node_id, value_id);
  AddInstAndPush<SemIR::UnaryOperatorNot>(
      context, node_id,
      {.type_id = context.insts().Get(value_id).type_id(),
       .operand_id = value_id});
  return true;
}

// Returns whether `partial` can be applied to `type_id`.
static auto CanBePartial(Context& context, SemIR::TypeId type_id) -> bool {
  if (auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id)) {
    return context.classes().Get(class_type->class_id).inheritance_kind !=
           SemIR::Class::InheritanceKind::Final;
  }
  // If a specific gives a type parameter another type, `partial T` has the
  // representation and the destructor of `T`. An error was diagnosed already.
  return IsTypeOfUnknownKind(context, type_id) ||
         type_id == SemIR::ErrorInst::TypeId;
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorPartialId node_id)
    -> bool {
  auto value_id = context.node_stack().PopExpr();
  auto inner_type = ExprAsType(context, node_id, value_id);

  if (!CanBePartial(context, inner_type.type_id)) {
    CARBON_DIAGNOSTIC(PartialOnFinal, Error,
                      "`partial` applied to final type {0}", SemIR::TypeId);
    context.emitter().Emit(node_id, PartialOnFinal, inner_type.type_id);
  }

  AddInstAndPush<SemIR::PartialType>(
      context, node_id,
      {.type_id = SemIR::TypeType::TypeId, .inner_id = inner_type.inst_id});
  return true;
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorPlusPlusId node_id)
    -> bool {
  return HandleUnaryOperator(context, node_id, CoreIdentifier::Inc);
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorRefId node_id)
    -> bool {
  auto expr_id = context.node_stack().PopExpr();
  auto ref_id = AddInst<SemIR::RefTagExpr>(
      context, node_id,
      {.type_id = context.insts().Get(expr_id).type_id(), .expr_id = expr_id});
  context.node_stack().Push(node_id, ref_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorStarId node_id)
    -> bool {
  auto base_id = context.node_stack().PopExpr();
  context.node_stack().Push(
      node_id, PerformPointerDereference(context, node_id, base_id,
                                         PointerDereferenceKind::Star));
  return true;
}

// Adds the branch for a short circuit operand.
static auto HandleShortCircuitOperand(Context& context, Parse::NodeId node_id,
                                      bool is_or) -> bool {
  // Convert the condition to `bool`.
  auto [cond_node, cond_value_id] = context.node_stack().PopExprWithNodeId();
  cond_value_id = ConvertToBoolValue(context, node_id, cond_value_id);
  auto bool_type_id = context.insts().Get(cond_value_id).type_id();

  // Compute the branch value: the condition for `and`, inverted for `or`.
  SemIR::InstId branch_value_id =
      is_or ? AddInst<SemIR::UnaryOperatorNot>(
                  context, node_id,
                  {.type_id = bool_type_id, .operand_id = cond_value_id})
            : cond_value_id;
  auto short_circuit_result_id = AddInst<SemIR::BoolLiteral>(
      context, node_id,
      {.type_id = bool_type_id, .value = SemIR::BoolValue::From(is_or)});

  // Create a block for the right-hand side and for the continuation.
  auto rhs_block_id =
      AddDominatedBlockAndBranchIf(context, node_id, branch_value_id);
  auto end_block_id = AddDominatedBlockAndBranchWithArg(
      context, node_id, short_circuit_result_id);

  // Push the branch condition and result for use when handling the complete
  // expression.
  context.node_stack().Push(cond_node, branch_value_id);
  context.node_stack().Push(cond_node, short_circuit_result_id);

  // Push the resumption and the right-hand side blocks, and start emitting the
  // right-hand operand, which owns the cleanups registered within it; see
  // `BeginConditionalExprOperand`.
  BeginConditionalExpr(context, context.inst_block_stack().Pop());
  context.inst_block_stack().Push(end_block_id);
  context.inst_block_stack().Push(rhs_block_id);
  context.region_stack().AddToRegion(rhs_block_id, node_id);
  BeginConditionalExprOperand(context);

  // HandleShortCircuitOperator will follow, and doesn't need the operand on the
  // node stack.
  return true;
}

auto HandleParseNode(Context& context, Parse::ShortCircuitOperandAndId node_id)
    -> bool {
  return HandleShortCircuitOperand(context, node_id, /*is_or=*/false);
}

auto HandleParseNode(Context& context, Parse::ShortCircuitOperandOrId node_id)
    -> bool {
  return HandleShortCircuitOperand(context, node_id, /*is_or=*/true);
}

// Short circuit operator handling is uniform because the branching logic
// occurs during operand handling.
static auto HandleShortCircuitOperator(Context& context, Parse::NodeId node_id)
    -> bool {
  if (!context.scope_stack().IsInFunctionScope()) {
    return context.TODO(node_id,
                        "Control flow expressions are currently only supported "
                        "inside functions.");
  }
  auto [rhs_node, rhs_id] = context.node_stack().PopExprWithNodeId();
  auto short_circuit_result_id = context.node_stack().PopExpr();
  auto branch_value_id = context.node_stack().PopExpr();

  // The first operand is wrapped in a ShortCircuitOperand, which we
  // already handled by creating a RHS block and a resumption block, which
  // are the current block and its enclosing block. Finish the right-hand
  // operand and set its cleanups aside.
  rhs_id = ConvertToBoolValue(context, node_id, rhs_id);
  if (!EndConditionalExprOperand(context, node_id, rhs_id)) {
    return false;
  }

  // When the second operand is evaluated, the result of `and` and `or` is
  // its value.
  auto resume_block_id = context.inst_block_stack().PeekOrAdd(/*depth=*/1);
  AddInst<SemIR::BranchWithArg>(
      context, node_id, {.target_id = resume_block_id, .arg_id = rhs_id});
  context.inst_block_stack().Pop();
  context.region_stack().AddToRegion(resume_block_id, node_id);

  // Collect the result from either the first or second operand.
  auto result_id = AddInst<SemIR::BlockArg>(
      context, node_id,
      {.type_id = context.insts().Get(rhs_id).type_id(),
       .block_id = resume_block_id});
  SetBlockArgResultBeforeConstantUse(context, result_id, branch_value_id,
                                     rhs_id, short_circuit_result_id);
  FinishConditionalExpr(context);
  context.node_stack().Push(node_id, result_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::ShortCircuitOperatorAndId node_id)
    -> bool {
  return HandleShortCircuitOperator(context, node_id);
}

auto HandleParseNode(Context& context, Parse::ShortCircuitOperatorOrId node_id)
    -> bool {
  return HandleShortCircuitOperator(context, node_id);
}

}  // namespace Carbon::Check
