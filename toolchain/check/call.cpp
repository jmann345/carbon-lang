// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/call.h"

#include <algorithm>
#include <optional>
#include <string>
#include <utility>

#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringRef.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/call.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/thunk.h"
#include "toolchain/check/deduce.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/function.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/literal.h"
#include "toolchain/check/structural_conformance.h"
#include "toolchain/check/thunk.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/entity_with_params_base.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/overload_set.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

namespace {
// Entity kinds, for diagnostics. Converted to an int for a select.
enum class EntityKind : uint8_t {
  Function = 0,
  GenericClass = 1,
  GenericInterface = 2,
  GenericNamedConstraint = 3,
};
}  // namespace

// Diagnoses and returns false if the number of explicit arguments is outside
// [callee_arity - arity_lower_bound_margin, callee_arity].
static auto CheckCallArity(Context& context, SemIR::LocId loc_id,
                           const SemIR::EntityWithParamsBase& entity,
                           EntityKind entity_kind_for_diagnostic,
                           SemIR::InstId self_id,
                           llvm::ArrayRef<SemIR::InstId> arg_ids,
                           int32_t arity_lower_bound_margin) -> bool {
  // Check that the arity exactly matches or is the upper bound of the explicit
  // arguments.
  auto param_patterns =
      context.inst_blocks().GetOrEmpty(entity.param_patterns_id);
  size_t expected_args_size =
      param_patterns.size() - (self_id.has_value() ? 1 : 0);
  CARBON_CHECK(static_cast<size_t>(arity_lower_bound_margin) <=
               expected_args_size);
  size_t size_lower_bound =
      expected_args_size - static_cast<size_t>(arity_lower_bound_margin);
  if (arg_ids.size() < size_lower_bound ||
      arg_ids.size() > expected_args_size) {
    CARBON_DIAGNOSTIC(CallArgCountMismatch, Error,
                      "{0} argument{0:s} passed to "
                      "{1:=0:function|=1:generic class|=2:generic "
                      "interface|=3:generic constraint}"
                      " expecting {2} argument{2:s}",
                      Diagnostics::IntAsSelect, Diagnostics::IntAsSelect,
                      Diagnostics::IntAsSelect);
    CARBON_DIAGNOSTIC_LABEL(
        InCallToEntity,
        "calling {0:=0:function|=1:generic class|=2:generic "
        "interface|=3:generic constraint}"
        " declared here",
        Diagnostics::IntAsSelect);
    auto diag = context.emitter().Build(
        loc_id, CallArgCountMismatch, arg_ids.size(),
        static_cast<int>(entity_kind_for_diagnostic), expected_args_size);
    // Only attach a label when the declaration has a location distinct from
    // the call's.
    auto decl_loc_id =
        context.insts().GetCanonicalLocId(entity.latest_decl_id());
    if (decl_loc_id.has_value() &&
        decl_loc_id != context.insts().GetCanonicalLocId(loc_id)) {
      diag.Attach(LocIdForDiagnostics::DeclaredName(entity.latest_decl_id()),
                  InCallToEntity, static_cast<int>(entity_kind_for_diagnostic));
    }
    diag.Emit();
    return false;
  }
  return true;
}

// Resolves the callee expression in a call to a specific callee, or diagnoses
// if no specific callee can be identified. This determines any compile-time
// arguments, but doesn't check that the runtime arguments are convertible to
// the parameter types. It also verifies that the number of arguments is within
// the range [callee_arity - arity_lower_bound_margin, callee_arity]. This
// allows arity matching when the callee has default arguments for some
// subpatterns. In all other cases supply the default value `0` for exact arity
// checking.
//
// `self_id` and `arg_ids` are the self argument and explicit arguments in the
// call.
//
// Returns a `SpecificId` for the specific callee, `SpecificId::None` if the
// callee is not generic, or `nullopt` if an error has been diagnosed.
static auto ResolveCalleeInCall(Context& context, SemIR::LocId loc_id,
                                const SemIR::EntityWithParamsBase& entity,
                                EntityKind entity_kind_for_diagnostic,
                                SemIR::SpecificId enclosing_specific_id,
                                SemIR::InstId self_id,
                                llvm::ArrayRef<SemIR::InstId> arg_ids,
                                int32_t arity_lower_bound_margin = 0)
    -> std::optional<SemIR::SpecificId> {
  if (!CheckCallArity(context, loc_id, entity, entity_kind_for_diagnostic,
                      self_id, arg_ids, arity_lower_bound_margin)) {
    return std::nullopt;
  }

  // Perform argument deduction.
  auto specific_id = SemIR::SpecificId::None;
  if (entity.generic_id.has_value()) {
    specific_id = DeduceGenericCallArguments(
        context, loc_id, entity.generic_id, enclosing_specific_id,
        entity.implicit_param_patterns_id, entity.param_patterns_id, self_id,
        arg_ids);
    if (!specific_id.has_value()) {
      return std::nullopt;
    }
  }
  return specific_id;
}

// Performs a call where the callee is the name of a generic class, such as
// `Vector(i32)`.
static auto PerformCallToGenericClass(Context& context, SemIR::LocId loc_id,
                                      SemIR::ClassId class_id,
                                      SemIR::SpecificId enclosing_specific_id,
                                      llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> SemIR::InstId {
  // An explicit call to Core.Array uses the same bound as `array(T, N)`.
  // Normalize before deduction so both spellings name the same specific.
  SemIR::InstId array_args[] = {SemIR::InstId::None, SemIR::InstId::None};
  const auto& callee = context.classes().Get(class_id);
  if (arg_ids.size() == 2 && !enclosing_specific_id.has_value() &&
      context.constant_values().Get(arg_ids[1]).is_symbolic() &&
      context.name_scopes().IsCorePackage(callee.parent_scope_id) &&
      context.names().GetAsStringIfIdentifier(callee.name_id) == "Array") {
    auto params = context.inst_blocks().GetOrEmpty(callee.param_patterns_id);
    if (params.size() == 2 &&
        context.insts().TryGetAsIfValid<SemIR::SymbolicBindingPattern>(
            context.constant_values().GetConstantInstId(params[1])) &&
        context.types().Is<SemIR::IntLiteralType>(
            GetExpectedScrutineeTypeInSpecific(context, params[1],
                                               SemIR::SpecificId::None))) {
      array_args[0] = arg_ids[0];
      array_args[1] = GetArrayBoundArgument(context, arg_ids[1]);
      arg_ids = array_args;
    }
  }
  const auto& generic_class = context.classes().Get(class_id);
  auto callee_specific_id =
      ResolveCalleeInCall(context, loc_id, generic_class,
                          EntityKind::GenericClass, enclosing_specific_id,
                          /*self_id=*/SemIR::InstId::None, arg_ids);
  if (!callee_specific_id) {
    return SemIR::ErrorInst::InstId;
  }
  return GetOrAddInst<SemIR::ClassType>(context, loc_id,
                                        {.type_id = SemIR::TypeType::TypeId,
                                         .class_id = class_id,
                                         .specific_id = *callee_specific_id});
}

static auto EntityFromInterfaceOrNamedConstraint(
    Context& context, SemIR::InterfaceId interface_id)
    -> const SemIR::EntityWithParamsBase& {
  return context.interfaces().Get(interface_id);
}

static auto EntityFromInterfaceOrNamedConstraint(
    Context& context, SemIR::NamedConstraintId named_constraint_id)
    -> const SemIR::EntityWithParamsBase& {
  return context.named_constraints().Get(named_constraint_id);
}

// Performs a call where the callee is the name of a generic interface or named
// constraint, such as `AddWith(i32)`.
template <typename IdT>
  requires SameAsOneOf<IdT, SemIR::InterfaceId, SemIR::NamedConstraintId>
static auto PerformCallToGenericInterfaceOrNamedConstaint(
    Context& context, SemIR::LocId loc_id, IdT id,
    SemIR::SpecificId enclosing_specific_id,
    llvm::ArrayRef<SemIR::InstId> arg_ids) -> SemIR::InstId {
  const auto& entity = EntityFromInterfaceOrNamedConstraint(context, id);

  auto entity_kind_for_diagnostic = EntityKind::GenericInterface;
  if constexpr (std::same_as<IdT, SemIR::NamedConstraintId>) {
    entity_kind_for_diagnostic = EntityKind::GenericNamedConstraint;
  }
  auto callee_specific_id =
      ResolveCalleeInCall(context, loc_id, entity, entity_kind_for_diagnostic,
                          enclosing_specific_id,
                          /*self_id=*/SemIR::InstId::None, arg_ids);
  if (!callee_specific_id) {
    return SemIR::ErrorInst::InstId;
  }
  std::optional<SemIR::FacetType> facet_type;
  if constexpr (std::same_as<IdT, SemIR::InterfaceId>) {
    facet_type = FacetTypeFromInterface(context, id, *callee_specific_id);
  } else {
    facet_type = FacetTypeFromNamedConstraint(context, id, *callee_specific_id);
  }
  return GetOrAddInst(context, loc_id, *facet_type);
}

// Builds an appropriate specific function for the callee, also handling
// instance binding.
static auto BuildCalleeSpecificFunction(
    Context& context, SemIR::LocId loc_id, SemIR::InstId callee_id,
    SemIR::InstId callee_function_self_type_id,
    SemIR::SpecificId callee_specific_id) -> SemIR::InstId {
  auto generic_callee_id = callee_id;

  // Strip off a bound_method so that we can form a constant specific callee.
  auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
      context.sem_ir(), callee_id, SemIR::SpecificId::None);
  if (bound_method) {
    generic_callee_id = bound_method->function_decl_id;
  }

  // Form a specific callee.
  if (callee_function_self_type_id.has_value()) {
    // This is an associated function in an interface; the callee is the
    // specific function in the impl that corresponds to the specific function
    // we deduced.
    callee_id = GetOrAddInst<SemIR::SpecificImplFunction>(
        context, SemIR::LocId(generic_callee_id),
        {.type_id =
             GetSingletonType(context, SemIR::SpecificFunctionType::TypeInstId),
         .callee_id = generic_callee_id,
         .specific_id = callee_specific_id});
  } else {
    // This is a regular generic function. The callee is the specific function
    // we deduced.
    callee_id = GetOrAddInst<SemIR::SpecificFunction>(
        context, SemIR::LocId(generic_callee_id),
        {.type_id =
             GetSingletonType(context, SemIR::SpecificFunctionType::TypeInstId),
         .callee_id = generic_callee_id,
         .specific_id = callee_specific_id});
  }

  // Add the `self` argument back if there was one.
  if (bound_method) {
    callee_id =
        GetOrAddInst<SemIR::BoundMethod>(context, loc_id,
                                         {.type_id = bound_method->type_id,
                                          .object_id = bound_method->object_id,
                                          .function_decl_id = callee_id});
  }

  return callee_id;
}

// Requires the pointee type that a builtin call's lowering must size to be
// complete at the call. `pointer.offset` strides by the pointee of its first
// parameter and `heap.allocate` multiplies the count by the pointee of its
// result's inner pointer; lowering represents an incomplete type as an opaque
// LLVM struct with no size (`FileContext::GetTypeAndDIType`), which nothing
// downstream can recover from. Nothing else at such a call completes the
// pointee: a pointer type is complete without its pointee, so
// `fn A(n: i64) -> MaybeUnformed(i32*) { return Alloc(i32, n); }` otherwise
// never completes `i32`. For a symbolic pointee this records a
// `RequireCompleteType` in the enclosing generic, so the requirement is
// enforced on each specific, in the specific's file.
static auto RequireBuiltinCallPointeeComplete(
    Context& context, SemIR::LocId loc_id, const SemIR::Function& callee,
    SemIR::TypeId return_type_id, SemIR::InstBlockId args_id) -> void {
  auto pointer_type_id = SemIR::TypeId::None;
  llvm::StringLiteral builtin_name = "";
  switch (callee.GetBuiltinFunctionKind(context.sem_ir())) {
    case SemIR::BuiltinFunctionKind::PointerOffset: {
      auto arg_ids = context.inst_blocks().GetOrEmpty(args_id);
      if (arg_ids.empty()) {
        return;
      }
      pointer_type_id = context.insts().Get(arg_ids[0]).type_id();
      builtin_name = "pointer.offset";
      break;
    }
    case SemIR::BuiltinFunctionKind::HeapAllocate: {
      // The result is `MaybeUnformed(T*)`; in the prelude an adapter class
      // (`Core.MaybeUnformed`), so unwrap adapters first. The return type was
      // just completed by `CheckFunctionReturnPatternType`, so the adapted
      // type is resolved in the callee's specific.
      auto maybe_unformed = context.types().TryGetAs<SemIR::MaybeUnformedType>(
          context.types().GetTransitiveAdaptedType(return_type_id));
      if (!maybe_unformed) {
        return;
      }
      pointer_type_id =
          context.types().GetTypeIdForTypeInstId(maybe_unformed->inner_id);
      builtin_name = "heap.allocate";
      break;
    }
    default:
      return;
  }
  auto pointer_type =
      context.types().TryGetAs<SemIR::PointerType>(pointer_type_id);
  if (!pointer_type) {
    // An earlier error, or a signature the builtin's validation rejected.
    return;
  }
  auto pointee_type_id =
      context.types().GetTypeIdForTypeInstId(pointer_type->pointee_id);
  RequireCompleteType(context, pointee_type_id, loc_id, [&] {
    CARBON_DIAGNOSTIC(
        IncompleteTypeInBuiltinCall, Error,
        "pointee type {0} is incomplete in call to builtin function {1}",
        SemIR::TypeId, std::string);
    return context.emitter().Build(loc_id, IncompleteTypeInBuiltinCall,
                                   pointee_type_id, builtin_name.str());
  });
}

// Returns whether `arg_id` is a pack expansion argument, `... expression`.
static auto IsPackExpansionArg(Context& context, SemIR::InstId arg_id) -> bool {
  return context.insts().Is<SemIR::PackExpansionExpr>(arg_id);
}

// Diagnoses a pack expansion argument for a callee without a pack expansion
// parameter to match it.
static auto DiagnosePackExpansionArgWithoutPackParam(Context& context,
                                                     SemIR::InstId arg_id)
    -> void {
  CARBON_DIAGNOSTIC(PackExpansionArgWithoutPackParam, Error,
                    "pack expansion argument is not matched by a pack "
                    "expansion parameter");
  context.emitter().Emit(arg_id, PackExpansionArgWithoutPackParam);
}

// Returns the index of the pack expansion pattern in `function`'s parameter
// patterns, or `nullopt` if it has none. An imported pattern is found through
// its constant value; a local pattern whose operand was diagnosed has an error
// constant value, and is found by its kind.
static auto FindPackExpansionParam(Context& context,
                                   const SemIR::Function& function)
    -> std::optional<size_t> {
  for (auto [index, pattern_id] : llvm::enumerate(
           context.inst_blocks().GetOrEmpty(function.param_patterns_id))) {
    if (context.insts().Is<SemIR::PackExpansionPattern>(pattern_id)) {
      return index;
    }
    auto const_inst_id =
        context.constant_values().GetConstantInstId(pattern_id);
    if (const_inst_id.has_value() &&
        context.insts().Is<SemIR::PackExpansionPattern>(const_inst_id)) {
      return index;
    }
  }
  return std::nullopt;
}

// Matches a call's arguments against a variadic callee's parameters
// (docs/design/variadics.md, "Pattern matching"). The arguments before and
// after the pack expansion pattern match the parameters before and after it one
// to one, and the run of arguments between them becomes the pattern's single
// scrutinee: a `PackLiteral` of those arguments, or a forwarded pack expansion
// argument on its own. Returns `false` after diagnosing.
static auto GroupPackArguments(
    Context& context, SemIR::LocId loc_id, const SemIR::Function& function,
    SemIR::InstId self_id, llvm::ArrayRef<SemIR::InstId> arg_ids,
    llvm::SmallVectorImpl<SemIR::InstId>& grouped_arg_ids) -> bool {
  auto is_expansion = [&](SemIR::InstId arg_id) {
    return IsPackExpansionArg(context, arg_id);
  };
  auto pack_index = FindPackExpansionParam(context, function);
  if (!pack_index) {
    if (const auto* it = llvm::find_if(arg_ids, is_expansion);
        it != arg_ids.end()) {
      DiagnosePackExpansionArgWithoutPackParam(context, *it);
      return false;
    }
    grouped_arg_ids.assign(arg_ids.begin(), arg_ids.end());
    return true;
  }

  auto param_patterns =
      context.inst_blocks().GetOrEmpty(function.param_patterns_id);
  // The pack's operand was diagnosed at the declaration, so the pack's arity
  // and element type are unknown.
  if (context.constant_values().Get(param_patterns[*pack_index]) ==
      SemIR::ErrorInst::ConstantId) {
    return false;
  }
  // A bound `self` matches the first explicit parameter. When that is not the
  // `self` pattern, the declaration put `self` after it, which was diagnosed
  // there (`SelfNotFirstParam`).
  size_t self_size = 0;
  if (self_id.has_value()) {
    if (!SemIR::IsSelfPattern(context.sem_ir(), param_patterns.front())) {
      return false;
    }
    self_size = 1;
  }
  size_t num_params = param_patterns.size() - self_size;
  size_t num_before = *pack_index - self_size;
  size_t num_after = num_params - num_before - 1;
  if (arg_ids.size() < num_before + num_after) {
    CARBON_DIAGNOSTIC(CallArgCountTooFewForPack, Error,
                      "{0} argument{0:s} passed to function expecting at "
                      "least {1} argument{1:s}",
                      Diagnostics::IntAsSelect, Diagnostics::IntAsSelect);
    CARBON_DIAGNOSTIC_LABEL(InCallToVariadicFunction,
                            "calling function declared here");
    context.emitter()
        .Build(loc_id, CallArgCountTooFewForPack, arg_ids.size(),
               num_before + num_after)
        .Attach(LocIdForDiagnostics::DeclaredName(function.latest_decl_id()),
                InCallToVariadicFunction)
        .Emit();
    return false;
  }

  // A pack expansion argument's arity is not known until monomorphization, so
  // it cannot be split to match a parameter that is not a pack expansion
  // (docs/design/variadics.md, "Typechecking pattern matches").
  for (auto arg_id : llvm::concat<const SemIR::InstId>(
           arg_ids.take_front(num_before), arg_ids.take_back(num_after))) {
    if (is_expansion(arg_id)) {
      CARBON_DIAGNOSTIC(PackExpansionArgForSingularParam, Error,
                        "pack expansion argument cannot match a parameter "
                        "that is not a pack expansion");
      context.emitter().Emit(arg_id, PackExpansionArgForSingularParam);
      return false;
    }
  }

  auto pack_arg_ids = arg_ids.drop_front(num_before).drop_back(num_after);
  auto pack_arg_id = SemIR::InstId::None;
  if (llvm::any_of(pack_arg_ids, is_expansion)) {
    // Merging a pack expansion argument with other arguments would deduce an
    // arity `N + k`, and the arity has no `+` yet.
    if (pack_arg_ids.size() != 1) {
      context.TODO(loc_id,
                   "pack expansion argument merged with other arguments for "
                   "the same pack");
      return false;
    }
    pack_arg_id = pack_arg_ids.front();
  } else {
    llvm::SmallVector<SemIR::InstId> type_inst_ids;
    type_inst_ids.reserve(pack_arg_ids.size());
    for (auto arg_id : pack_arg_ids) {
      type_inst_ids.push_back(
          context.types().GetTypeInstId(context.insts().Get(arg_id).type_id()));
    }
    pack_arg_id = AddInst<SemIR::PackLiteral>(
        context,
        pack_arg_ids.empty() ? loc_id : SemIR::LocId(pack_arg_ids.front()),
        {.type_id = GetTupleType(context, type_inst_ids),
         .elements_id = context.inst_blocks().Add(pack_arg_ids)});
  }

  grouped_arg_ids.assign(arg_ids.begin(), arg_ids.begin() + num_before);
  grouped_arg_ids.push_back(pack_arg_id);
  grouped_arg_ids.append(arg_ids.end() - num_after, arg_ids.end());
  return true;
}

auto PerformCallToFunction(Context& context, SemIR::LocId loc_id,
                           SemIR::InstId callee_id,
                           const SemIR::CalleeFunction& callee_function,
                           llvm::ArrayRef<SemIR::InstId> arg_ids,
                           bool is_desugared) -> SemIR::InstId {
  // If the callee is a generic function, determine the generic argument values
  // for the call. Also check the arity of the function against the arguments,
  // with allowance for default argument values.
  const auto& function = context.functions().Get(callee_function.function_id);

  // A `self` in the implicit parameter list was diagnosed where the function
  // is declared. Such a parameter can be neither deduced nor passed, so the
  // call has no arguments to give it. The call is not checked further, so a
  // wrong number of arguments gets no diagnostic of its own.
  if (FindSelfPattern(context, function.implicit_param_patterns_id)
          .has_value()) {
    return SemIR::ErrorInst::InstId;
  }

  // A variadic callee matches a run of the arguments with its pack expansion
  // pattern; group that run into the pattern's single scrutinee.
  llvm::SmallVector<SemIR::InstId> grouped_arg_ids;
  if (!GroupPackArguments(context, loc_id, function, callee_function.self_id,
                          arg_ids, grouped_arg_ids)) {
    return SemIR::ErrorInst::InstId;
  }
  arg_ids = grouped_arg_ids;
  // A callee that is already a `SpecificFunction`, such as the one an exported
  // C++ template specialization's thunk calls, keeps its specific.
  auto callee_const_id = context.constant_values().GetConstantInstId(callee_id);
  bool is_resolved =
      callee_const_id.has_value() &&
      context.insts().Is<SemIR::SpecificFunction>(callee_const_id);
  std::optional<SemIR::SpecificId> callee_specific_id;
  if (!is_resolved) {
    callee_specific_id = ResolveCalleeInCall(
        context, loc_id, function, EntityKind::Function,
        callee_function.enclosing_specific_id, callee_function.self_id, arg_ids,
        function.default_value_arity);
  } else if (CheckCallArity(context, loc_id, function, EntityKind::Function,
                            callee_function.self_id, arg_ids,
                            function.default_value_arity)) {
    callee_specific_id = callee_function.resolved_specific_id;
  }
  if (!callee_specific_id) {
    return SemIR::ErrorInst::InstId;
  }

  if (callee_specific_id->has_value() && !is_resolved) {
    callee_id = BuildCalleeSpecificFunction(context, loc_id, callee_id,
                                            callee_function.self_type_id,
                                            *callee_specific_id);
  }

  auto& callee = context.functions().Get(callee_function.function_id);

  // We can't call a function before its return type is known. This happens for
  // a function with a deduced return type that is called from within its own
  // body, or from the body of a class member function that precedes it. Within
  // a generic function's body, after its return type is deduced, it can still
  // only be called with its own generic parameters as arguments. And when a
  // generic function is instantiated, the instantiation can't call the same
  // specific before reaching the point where its return type is deduced.
  if (!ResolveReturnTypeInSpecific(context, loc_id, callee,
                                   *callee_specific_id)) {
    CARBON_DIAGNOSTIC(CallBeforeReturnTypeDeduced, Error,
                      "call to `{0}` before its return type is known",
                      SemIR::NameId);
    CARBON_DIAGNOSTIC_LABEL(
        ReturnTypeDeducedFromDefinition,
        "return type of `{0}` is deduced from its definition", SemIR::NameId);
    context.emitter()
        .Build(loc_id, CallBeforeReturnTypeDeduced, callee.name_id)
        .Attach(callee.latest_decl_id(), ReturnTypeDeducedFromDefinition,
                callee.name_id)
        .Emit();
    return SemIR::ErrorInst::InstId;
  }

  auto return_type_id =
      callee.GetDeclaredReturnType(context.sem_ir(), *callee_specific_id);
  if (!return_type_id.has_value()) {
    return_type_id = GetTupleType(context, {});
  }

  auto return_arg_id = SemIR::InstId::None;
  if (callee.return_pattern_id.has_value()) {
    Diagnostics::ContextScope diagnostic_context(
        &context.emitter(), [&](auto& builder) {
          CARBON_DIAGNOSTIC_LABEL(IncompleteReturnTypeHere,
                                  "return type declared here");
          builder.Attach(callee.return_pattern_id, IncompleteReturnTypeHere);
        });
    auto arg_type_id = CheckFunctionReturnPatternType(
        context, loc_id, callee.return_pattern_id, *callee_specific_id);
    if (arg_type_id == SemIR::ErrorInst::TypeId) {
      return_type_id = SemIR::ErrorInst::TypeId;
    } else if (callee.call_param_ranges.return_size() > 0 &&
               SemIR::InitRepr::ForType(context.sem_ir(), arg_type_id)
                   .MightBeInPlace()) {
      // Tentatively use storage for a temporary as the return argument.
      // This will be replaced if necessary when we perform initialization.
      // Only do this if the callee has a return parameter to receive it;
      // functions that return by reference or by value don't.
      return_arg_id = AddInst<SemIR::TemporaryStorage>(
          context, loc_id, {.type_id = arg_type_id});
    }
  }
  // Convert the arguments to match the parameters.
  auto converted_args_id =
      ConvertCallArgs(context, loc_id, callee_function.self_id, arg_ids,
                      return_arg_id, callee, *callee_specific_id, is_desugared);
  if (callee.special_function_kind ==
      SemIR::Function::SpecialFunctionKind::Builtin) {
    RequireBuiltinCallPointeeComplete(context, loc_id, callee, return_type_id,
                                      converted_args_id);
  }
  auto special_function_kind = callee.special_function_kind;
  if (special_function_kind == SemIR::Function::SpecialFunctionKind::Thunk &&
      ThunkConvertsResult(context,
                          context.sem_ir().thunks().Get(callee.thunk_id()))) {
    // Call the thunk like any other function: it converts the result.
    special_function_kind = SemIR::Function::SpecialFunctionKind::None;
  }
  switch (special_function_kind) {
    case SemIR::Function::SpecialFunctionKind::Thunk: {
      // If we're about to form a direct call to a thunk, inline it.
      const auto& thunk_info = context.sem_ir().thunks().Get(callee.thunk_id());
      LoadImportRef(context, thunk_info.callee_id);

      // Name the thunk target within the enclosing scope of the thunk.
      auto thunk_ref_id =
          BuildNameRef(context, loc_id, callee.name_id, thunk_info.callee_id,
                       callee_function.enclosing_specific_id);

      auto param_pattern_ids =
          context.inst_blocks().Get(context.functions()
                                        .Get(callee_function.function_id)
                                        .param_patterns_id);

      // This recurses back into `PerformCall`. However, we never form a thunk
      // to a thunk, so we only recurse once.
      return PerformThunkCall(context, loc_id, callee_function.function_id,
                              param_pattern_ids,
                              context.inst_blocks().Get(converted_args_id),
                              thunk_ref_id, thunk_info.override_self_type_id);
    }

    case SemIR::Function::SpecialFunctionKind::HasCppThunk: {
      return PerformCppThunkCall(context, loc_id, callee_function.function_id,
                                 context.inst_blocks().Get(converted_args_id),
                                 callee.cpp_thunk_decl_id());
    }

    case SemIR::Function::SpecialFunctionKind::None:
    case SemIR::Function::SpecialFunctionKind::Builtin:
    case SemIR::Function::SpecialFunctionKind::Generated:
    case SemIR::Function::SpecialFunctionKind::CppThunk:
    case SemIR::Function::SpecialFunctionKind::CppFunctionPointerThunk: {
      return GetOrAddInst<SemIR::Call>(context, loc_id,
                                       {.type_id = return_type_id,
                                        .callee_id = callee_id,
                                        .args_id = converted_args_id});
    }
  }
}

namespace {
// Why a candidate member of an `overload fn` set was rejected, for the
// `OverloadCandidateRejected` note. Converted to an int for a select.
enum class OverloadRejectReason : uint8_t {
  Arity = 0,
  Conversion = 1,
  Deduction = 2,
  ReceiverOnNonMethod = 3,
};

// The outcome of probing one candidate member.
struct OverloadProbeResult {
  // Why the candidate was rejected; `nullopt` if it was accepted.
  std::optional<OverloadRejectReason> reject_reason;
  // The error that the probe trapped, if one rejected the candidate.
  std::string error;
  // Whether an error was reported, which doesn't say whether the candidate
  // accepts the call: a 0.1 gate, or an error in something that is kept and
  // that the call is the first to use, such as a specific. The whole call is an
  // error then, and no further candidate is tried.
  bool gated = false;
};
}  // namespace

// Returns the range of explicit argument counts a member accepts, keyed on
// whether the call binds a receiver, exactly as `ResolveCalleeInCall` computes
// it for the ordinary call `PerformCallToFunction` makes: from the parameter
// count less the member's trailing parameters with default values
// (`default_value_arity`) up to the parameter count. A call that omits
// defaulted arguments selects the member as it would call the same function
// alone; the commit's pattern match supplies the omitted values.
static auto GetExplicitArityRange(Context& context,
                                  const SemIR::Function& function,
                                  SemIR::InstId self_id)
    -> std::pair<size_t, size_t> {
  auto param_patterns =
      context.inst_blocks().GetOrEmpty(function.param_patterns_id);
  size_t expected_args_size =
      param_patterns.size() - (self_id.has_value() ? 1 : 0);
  // A receiver is bound only for a member with an explicit `self` parameter,
  // which has no default value, so the defaults never outnumber the arguments.
  auto default_value_arity = static_cast<size_t>(function.default_value_arity);
  CARBON_CHECK(default_value_arity <= expected_args_size);
  return {expected_args_size - default_value_arity, expected_args_size};
}

// Returns the leaf parameter pattern of a parameter pattern, looking through
// binding and `var` wrappers (and, for an imported member, the import refs
// that carry its patterns), or `None` if there is none.
static auto GetLeafParamPattern(Context& context, SemIR::InstId pattern_id)
    -> SemIR::InstId {
  while (true) {
    if (auto const_inst_id =
            context.constant_values().GetConstantInstId(pattern_id);
        const_inst_id.has_value()) {
      pattern_id = const_inst_id;
    }
    auto inst = context.insts().Get(pattern_id);
    if (inst.Is<SemIR::AnyLeafParamPattern>()) {
      return pattern_id;
    }
    if (auto binding = inst.TryAs<SemIR::WrapperBindingPattern>()) {
      pattern_id = binding->subpattern_id;
    } else if (auto var_pattern = inst.TryAs<SemIR::AnyVarPattern>()) {
      pattern_id = var_pattern->subpattern_id;
    } else {
      return SemIR::InstId::None;
    }
  }
}

// The body of `ProbeOverloadCandidate`, run inside its scratch scope: deduces a
// generic member's arguments, then converts each supplied argument to its
// parameter type in the resulting specific. Parameters whose arguments the call
// omits have default values and are not probed: the commit's
// `CallerPatternMatch` supplies their defaults.
static auto ProbeOverloadCandidateInScratchScope(
    Context& context, SemIR::LocId loc_id, const SemIR::Function& function,
    SemIR::SpecificId enclosing_specific_id, SemIR::InstId self_id,
    llvm::ArrayRef<SemIR::InstId> arg_ids) -> OverloadProbeResult {
  auto param_pattern_ids =
      context.inst_blocks().GetOrEmpty(function.param_patterns_id);
  // The arity step admitted the call, so the arguments are a prefix of the
  // parameters and every omitted parameter is one of the trailing
  // `default_value_arity` parameters that have default values.
  CARBON_CHECK(arg_ids.size() <= param_pattern_ids.size() &&
               param_pattern_ids.size() - arg_ids.size() <=
                   static_cast<size_t>(function.default_value_arity));
  param_pattern_ids = param_pattern_ids.take_front(arg_ids.size());

  // An error rejects the candidate. A conversion that fails when it is
  // evaluated, such as that of the literal 300 to `i8`, diagnoses one and still
  // has a result.
  //
  // But a conversion can be the first to need something that is kept, such as
  // the export of a function to C++, a generated function or a specific. Unlike
  // a conversion, whatever builds a function or evaluates a specific pushes a
  // scope first, so only what is done in this scope is discarded.
  Diagnostics::TrapScope trap(
      &context.emitter(),
      [&context, scope_index = context.scope_stack().PeekIndex()] {
        return context.scope_stack().PeekIndex() == scope_index;
      });
  auto reject = [&](OverloadRejectReason reason) -> OverloadProbeResult {
    return {.reject_reason = reason,
            .error = trap.error() ? trap.error()->Format() : ""};
  };

  // (d) A generic member (or a member of a generic class, which carries the
  // class's bindings): non-diagnosing deduction, whose `Converted`
  // instructions the scratch scope discards. The commit re-deduces the same
  // arguments diagnosing; `MakeSpecific` deduplicates the specific.
  auto specific_id = enclosing_specific_id;
  if (function.generic_id.has_value()) {
    specific_id = DeduceGenericCallArguments(
        context, loc_id, function.generic_id, enclosing_specific_id,
        function.implicit_param_patterns_id, function.param_patterns_id,
        self_id, arg_ids.drop_front(self_id.has_value() ? 1 : 0),
        /*diagnose=*/false);
    if (!specific_id.has_value() || trap.error()) {
      return reject(OverloadRejectReason::Deduction);
    }
  }

  for (auto [index, arg_id, param_pattern_id] :
       llvm::enumerate(arg_ids, param_pattern_ids)) {
    if (index == 0 && self_id.has_value()) {
      // The bound receiver.
      continue;
    }
    auto param_type_id = GetExpectedScrutineeTypeInSpecific(
        context, param_pattern_id, specific_id);
    if (index == 0 && function.self_param_id.has_value()) {
      // An explicit receiver for a method member reached without a bound
      // receiver, such as `C.M(c, 1)`: argument 0 is matched against the
      // `self` pattern, which is positionally first as `CallerPatternMatch`
      // assumes (an imported member's `self_param_id` is a distinct import
      // ref from the entry in its parameter block, so position, not identity,
      // identifies it). A by-value `self` is a value conversion; a `ref self`
      // or `addr self` receiver is a 0.1 limit
      // (docs/design/functions_overloading.md, "0.1 limits", (xii)).
      auto leaf_id = GetLeafParamPattern(context, param_pattern_id);
      if (!leaf_id.has_value() ||
          !context.insts().Is<SemIR::ValueParamPattern>(leaf_id)) {
        context.TODO(loc_id,
                     "explicit receiver for a `ref self`/`addr self` "
                     "overload member");
        return reject(OverloadRejectReason::Conversion);
      }
    }
    if (TryConvertToValueOfType(context, SemIR::LocId(arg_id), arg_id,
                                param_type_id) == SemIR::ErrorInst::InstId ||
        trap.error()) {
      return reject(OverloadRejectReason::Conversion);
    }
  }
  return {};
}

// Probes whether a call's arguments select `function` — deducing a generic
// member's arguments and converting every supplied argument to the
// corresponding parameter — without diagnosing and without leaving any
// instruction, cleanup, or generic-region state behind. `arg_ids` is `self` (if
// bound) followed by the explicit arguments, zipped against the function's
// leading parameter patterns; the trailing parameters the call omits have
// default values, which the commit's `CallerPatternMatch` supplies. A bound
// receiver is never converted here: its presence was checked by the caller, and
// binding it is the commit's job. Converting an initializer in an argument
// leaves its storage alone (`PendingBlock::MergeReplacing`).
static auto ProbeOverloadCandidate(Context& context, SemIR::LocId loc_id,
                                   const SemIR::Function& function,
                                   SemIR::SpecificId enclosing_specific_id,
                                   SemIR::InstId self_id,
                                   llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> OverloadProbeResult {
  // Snapshot the enclosing block and the cleanup stack, then open a scratch
  // block and a fresh generic region so that conversions the probe performs
  // are discarded rather than added to the enclosing block or generic.
  auto enclosing_size =
      context.inst_block_stack().PeekCurrentBlockContents().size();
  auto cleanup_depth = context.scope_stack().cleanup_scope_depth();
  auto num_definitions = context.definitions_required_by_use().size();
  auto num_insts = context.insts().size();
  auto num_errors = context.emitter().num_errors();
  context.inst_block_stack().Push();
  context.generic_region_stack().Push({.generic_id = SemIR::GenericId::None});

  auto result = ProbeOverloadCandidateInScratchScope(
      context, loc_id, function, enclosing_specific_id, self_id, arg_ids);
  result.gated = context.emitter().num_errors() != num_errors;

  // Nothing calls the functions that the scratch block calls, so their
  // definitions are not required: resolving one can diagnose an error in it.
  // Keep what else was required, such as by a class that the probe completed.
  auto scratch_insts = context.inst_block_stack().PeekCurrentBlockContents();
  auto& definitions = context.definitions_required_by_use();
  definitions.erase(
      std::remove_if(definitions.begin() + num_definitions, definitions.end(),
                     [&](const auto& definition) {
                       auto use_loc_id = definition.first;
                       return use_loc_id.kind() == SemIR::LocId::Kind::InstId &&
                              llvm::is_contained(scratch_insts,
                                                 use_loc_id.inst_id());
                     }),
      definitions.end());

  CARBON_CHECK(
      llvm::all_of(context.generic_region_stack().PeekDependentInsts(),
                   [&](SemIR::InstId inst_id) {
                     return context.insts().GetRawIndex(inst_id) >= num_insts;
                   }),
      "Overload resolution probe took an instruction from the enclosing "
      "generic");

  // Unwind on every exit path: the scratch block, the generic region, and any
  // cleanups a materialized temporary registered during the probe (which
  // `PopAndDiscard` does not touch and the statement's cleanup emission would
  // otherwise `Destroy` in the enclosing block).
  context.generic_region_stack().Pop();
  context.inst_block_stack().PopAndDiscard();
  context.scope_stack().DiscardCleanupsSince(cleanup_depth);
  CARBON_CHECK(context.inst_block_stack().PeekCurrentBlockContents().size() ==
                       enclosing_size &&
                   context.scope_stack().cleanup_scope_depth() == cleanup_depth,
               "Overload resolution probe leaked into the enclosing block");
  return result;
}

// Performs a call where the callee is a Carbon `overload fn` set: resolves the
// call to the first member, in declaration order, that accepts the arguments
// (docs/design/functions_overloading.md, "First match in declaration order"),
// then performs the ordinary call to that member.
static auto PerformCallToOverloadSet(Context& context, SemIR::LocId loc_id,
                                     const SemIR::CalleeOverloadSet& overload,
                                     llvm::ArrayRef<SemIR::InstId> arg_ids,
                                     bool is_desugared) -> SemIR::InstId {
  // Erroneous arguments were diagnosed where they arose; the ordinary call
  // path stays silent on them too.
  if (llvm::is_contained(arg_ids, SemIR::ErrorInst::InstId)) {
    return SemIR::ErrorInst::InstId;
  }

  // A variadic member or a pack expansion argument would need the probe to
  // group the arguments for each member.
  if (llvm::any_of(arg_ids, [&](SemIR::InstId arg_id) {
        return IsPackExpansionArg(context, arg_id);
      })) {
    context.TODO(loc_id,
                 "pack expansion argument in a call to an overload set");
    return SemIR::ErrorInst::InstId;
  }

  // Resolution over template-dependent arguments happens after substitution
  // (docs/design/functions_overloading.md, "0.1 limits", (xi)). An argument
  // here belongs to a call that was not deferred, so a template-dependent one
  // is not supported yet.
  for (auto arg_id : arg_ids) {
    auto type_dependence = context.constant_values().GetDependence(
        context.types().GetConstantId(context.insts().Get(arg_id).type_id()));
    auto value_dependence = context.constant_values().GetDependence(
        context.constant_values().Get(arg_id));
    if (type_dependence == SemIR::ConstantDependence::Template ||
        value_dependence == SemIR::ConstantDependence::Template) {
      context.TODO(loc_id,
                   "overload resolution with template-dependent arguments");
      return SemIR::ErrorInst::InstId;
    }
  }

  // Copy what the loop needs out of the store: the commit path below may add
  // instructions and entities.
  const auto& overload_set =
      context.overload_sets().Get(overload.overload_set_id);
  auto name_id = overload_set.name_id;
  auto member_decl_ids = overload_set.member_decl_ids;
  auto self_id = overload.self_id;
  llvm::ArrayRef<SemIR::InstId> self_refs = {};
  if (self_id.has_value()) {
    self_refs = self_id;
  }
  auto all_arg_ids =
      llvm::to_vector<8>(llvm::concat<const SemIR::InstId>(self_refs, arg_ids));

  llvm::SmallVector<OverloadProbeResult, 4> rejections;
  for (auto member_decl_id : member_decl_ids) {
    auto function_id =
        context.insts().GetAs<SemIR::FunctionDecl>(member_decl_id).function_id;
    const auto& function = context.functions().Get(function_id);

    // (a) A bound receiver needs a member with a `self` pattern. The reverse
    // combination — a method member reached without a bound receiver — is a
    // legal call shape (`C.M(c, 1)`), matched by the probe.
    if (self_id.has_value() && !function.self_param_id.has_value()) {
      rejections.push_back(
          {.reject_reason = OverloadRejectReason::ReceiverOnNonMethod});
      continue;
    }

    // A variadic member is not probed; see above.
    if (FindPackExpansionParam(context, function)) {
      context.TODO(loc_id, "variadic member of an overload set");
      return SemIR::ErrorInst::InstId;
    }

    // (b) Arity, keyed on the call's receiver as the ordinary call path is.
    auto [min_args, max_args] =
        GetExplicitArityRange(context, function, self_id);
    if (arg_ids.size() < min_args || arg_ids.size() > max_args) {
      rejections.push_back({.reject_reason = OverloadRejectReason::Arity});
      continue;
    }

    // (d) Deduction for a generic member and (e) the conversion probe, both
    // inside one discard scope.
    auto probe = ProbeOverloadCandidate(context, loc_id, function,
                                        overload.enclosing_specific_id, self_id,
                                        all_arg_ids);
    if (probe.gated) {
      return SemIR::ErrorInst::InstId;
    }
    if (probe.reject_reason) {
      rejections.push_back(std::move(probe));
      continue;
    }

    // Commit: name the member afresh and run the ordinary call path on it,
    // reusing nothing the probe produced.
    auto callee_id = BuildNameRef(context, loc_id, name_id, member_decl_id,
                                  overload.enclosing_specific_id);
    if (self_id.has_value()) {
      callee_id = GetOrAddInst<SemIR::BoundMethod>(
          context, loc_id,
          {.type_id =
               GetSingletonType(context, SemIR::BoundMethodType::TypeInstId),
           .object_id = self_id,
           .function_decl_id = callee_id});
    }
    return PerformCallToFunction(
        context, loc_id, callee_id,
        GetCalleeAsFunction(context.sem_ir(), callee_id), arg_ids,
        is_desugared);
  }

  CARBON_DIAGNOSTIC(OverloadNoMatch, Error,
                    "no member of overload set `{0}` accepts this call",
                    SemIR::NameId);
  CARBON_DIAGNOSTIC_LABEL(
      OverloadCandidateRejected,
      "candidate {0:=0:takes a different number of arguments"
      "|=1:has a parameter its argument cannot implicitly "
      "convert to"
      "|=2:has generic parameters that could not be deduced"
      "|=3:is not an instance method, but the call provides a "
      "receiver}{1:: |}{2}",
      Diagnostics::IntAsSelect, Diagnostics::BoolAsSelect, std::string);
  auto builder = context.emitter().Build(loc_id, OverloadNoMatch, name_id);
  for (auto [member_decl_id, rejection] :
       llvm::zip_equal(member_decl_ids, rejections)) {
    builder.Attach(SemIR::LocId(member_decl_id), OverloadCandidateRejected,
                   static_cast<int>(*rejection.reject_reason),
                   !rejection.error.empty(), rejection.error);
  }
  builder.Emit();
  return SemIR::ErrorInst::InstId;
}

// Determines whether a C++ template call can be performed immediately
// (i.e. whether it is non-template-dependent).
static auto IsCppTemplateCallPerformable(Context& context,
                                         SemIR::InstId callee_id,
                                         llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> bool {
  CARBON_CHECK(OperandDependence(context.sem_ir(), callee_id) <
               SemIR::ConstantDependence::Template);

  for (auto arg_id : arg_ids) {
    if (context.constant_values().Get(arg_id).is_symbolic()) {
      return false;
    }
  }
  return true;
}

// Performs a call where the callee is a generic type. If it's not a generic
// type, produces a diagnostic.
static auto PerformCallToNonFunction(Context& context, SemIR::LocId loc_id,
                                     SemIR::InstId callee_id,
                                     llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> SemIR::InstId {
  auto type_inst =
      context.types().GetAsInst(context.insts().Get(callee_id).type_id());
  CARBON_KIND_SWITCH(type_inst) {
    case CARBON_KIND(SemIR::CppTemplateNameType template_name): {
      if (IsCppTemplateCallPerformable(context, callee_id, arg_ids)) {
        return PerformCallToCppTemplateName(context, loc_id,
                                            template_name.decl_id, arg_ids);
      }

      llvm::SmallVector<SemIR::InstId> inst_ids;
      inst_ids.push_back(callee_id);
      // Wrap symbolic template args in a `TemplateInst` so that all symbolic
      // arguments are treated as templates.
      for (auto arg_id : arg_ids) {
        if (context.constant_values().Get(arg_id).is_symbolic()) {
          auto arg = context.insts().Get(arg_id);
          inst_ids.push_back(
              AddInst(context, SemIR::LocId(arg_id),
                      SemIR::TemplateInst{.type_id = arg.type_id(),
                                          .inst_id = arg_id}));
        } else {
          inst_ids.push_back(arg_id);
        }
      }

      auto inst_block_id = context.inst_blocks().Add(inst_ids);
      return AddDependentActionSplice(
          context, loc_id,
          SemIR::CallAction{.type_id = SemIR::InstType::TypeId,
                            .inst_block_id = inst_block_id,
                            // Unused for non-function calls.
                            .is_desugared = SemIR::BoolValue::From(false)},
          SemIR::TypeInstId::None);
    }
    case CARBON_KIND(SemIR::StructuralRequirementType requirement_type): {
      // A requirement named with no self type that satisfies it is never
      // called.
      CheckCalleeIsNotStructuralRequirement(context, loc_id,
                                            requirement_type.function_id);
      return SemIR::ErrorInst::InstId;
    }
    case CARBON_KIND(SemIR::ParameterizedClassType param_class): {
      return PerformCallToGenericClass(context, loc_id, param_class.class_id,
                                       param_class.enclosing_specific_id,
                                       arg_ids);
    }
    case CARBON_KIND(SemIR::GenericInterfaceType generic_interface): {
      return PerformCallToGenericInterfaceOrNamedConstaint(
          context, loc_id, generic_interface.interface_id,
          generic_interface.enclosing_specific_id, arg_ids);
    }
    case CARBON_KIND(SemIR::GenericNamedConstraintType generic_constraint): {
      return PerformCallToGenericInterfaceOrNamedConstaint(
          context, loc_id, generic_constraint.named_constraint_id,
          generic_constraint.enclosing_specific_id, arg_ids);
    }
    default: {
      CARBON_DIAGNOSTIC(CallToNonCallable, Error,
                        "value of type {0} is not callable", TypeOfInstId);
      context.emitter().Emit(loc_id, CallToNonCallable, callee_id);
      return SemIR::ErrorInst::InstId;
    }
  }
}

static auto PerformCallToCppFunctionPointer(
    Context& context, SemIR::LocId loc_id, SemIR::InstId function_ptr_id,
    SemIR::CalleeCppFunctionPointer fn_ptr,
    llvm::ArrayRef<SemIR::InstId> arg_ids) -> SemIR::InstId {
  auto pointer_info =
      ImportFunctionPointerInvoke(context, loc_id, fn_ptr.function_type_id);
  if (pointer_info.decl_id == SemIR::ErrorInst::InstId) {
    // The pointer's `__invoke` function could not be imported (diagnosed), so
    // there is no callee to call. A fence thunk that could not be built is
    // diagnosed in `ImportFunctionPointerInvoke` and keeps the imported
    // `__invoke`, so the call below still diagnoses its own shape.
    return SemIR::ErrorInst::InstId;
  }
  SemIR::CalleeFunction callee_function = {
      .function_id = pointer_info.function_id,
      .enclosing_specific_id = SemIR::SpecificId::None,
      .resolved_specific_id = SemIR::SpecificId::None,
      .self_type_id = SemIR::InstId::None,
      .self_id = function_ptr_id};

  return PerformCallToFunction(context, loc_id, pointer_info.decl_id,
                               callee_function, arg_ids, /*is_desugared=*/true);
}

// Determines whether a call can be performed immediately (i.e. whether it is
// non-template-dependent).
static auto IsCallPerformable(Context& context, SemIR::InstId callee_id,
                              llvm::ArrayRef<SemIR::InstId> arg_ids) -> bool {
  if (OperandDependence(context.sem_ir(), callee_id) ==
      SemIR::ConstantDependence::Template) {
    return false;
  }
  for (auto arg_id : arg_ids) {
    if (OperandDependence(context.sem_ir(), arg_id) ==
        SemIR::ConstantDependence::Template) {
      return false;
    }
  }
  return true;
}

// Common logic for `PerformCall` and `PerformAction`.
static auto PerformCallHelper(Context& context, SemIR::LocId loc_id,
                              SemIR::InstId callee_id,
                              llvm::ArrayRef<SemIR::InstId> arg_ids,
                              bool is_desugared) {
  // A function's type has one value, the function (proposal 2875), so a
  // callee of function type with no constant value, such as a template's
  // parameter `h: G` once `G` is `<type of F>`, calls that function. The
  // callee expression has already been evaluated; only its value is replaced.
  if (!context.constant_values().Get(callee_id).is_constant()) {
    auto callee_type_id = context.insts().Get(callee_id).type_id();
    if (context.types().Is<SemIR::FunctionType>(callee_type_id)) {
      callee_id = AddInst<SemIR::StructValue>(
          context, loc_id,
          {.type_id = callee_type_id,
           .elements_id = SemIR::InstBlockId::Empty});
    }
  }

  // Try treating the callee as a function first.
  auto callee = GetCallee(context.sem_ir(), callee_id);

  // Only a Carbon function, or a member of an overload set, can have a pack
  // expansion parameter to match a pack expansion argument.
  if (!std::holds_alternative<SemIR::CalleeFunction>(callee) &&
      !std::holds_alternative<SemIR::CalleeOverloadSet>(callee) &&
      !std::holds_alternative<SemIR::CalleeError>(callee)) {
    for (auto arg_id : arg_ids) {
      if (IsPackExpansionArg(context, arg_id)) {
        DiagnosePackExpansionArgWithoutPackParam(context, arg_id);
        return SemIR::ErrorInst::InstId;
      }
    }
  }

  CARBON_KIND_SWITCH(callee) {
    case CARBON_KIND(SemIR::CalleeError _): {
      return SemIR::ErrorInst::InstId;
    }
    case CARBON_KIND(SemIR::CalleeFunction fn): {
      // A `template constraint` requirement `fn` is never the callee itself.
      if (!CheckCalleeIsNotStructuralRequirement(context, loc_id,
                                                 fn.function_id)) {
        return SemIR::ErrorInst::InstId;
      }
      return PerformCallToFunction(context, loc_id, callee_id, fn, arg_ids,
                                   is_desugared);
    }
    case CARBON_KIND(SemIR::CalleeCppFunctionPointer fn_ptr): {
      return PerformCallToCppFunctionPointer(context, loc_id, callee_id, fn_ptr,
                                             arg_ids);
    }
    case CARBON_KIND(SemIR::CalleeNonFunction _): {
      return PerformCallToNonFunction(context, loc_id, callee_id, arg_ids);
    }

    case CARBON_KIND(SemIR::CalleeCppOverloadSet overload): {
      return PerformCallToCppFunction(context, loc_id, callee_id,
                                      overload.cpp_overload_set_id,
                                      overload.self_id, arg_ids, is_desugared);
    }
    case CARBON_KIND(SemIR::CalleeOverloadSet overload): {
      return PerformCallToOverloadSet(context, loc_id, overload, arg_ids,
                                      is_desugared);
    }
  }
}

// Returns whether a call argument has a symbolic type that is not
// template-dependent, as a value `x: T` of a checked generic has, or is such a
// type, as the `T` of `Cpp.Twice(T, x)` is. A value of a concrete type is not,
// even when the value is symbolic, as `N` of `generic N: i32` is: its C++ type
// is known where the generic is defined, and so is the call.
static auto IsCheckedSymbolicCppArg(Context& context, SemIR::InstId arg_id)
    -> bool {
  auto type_id = context.insts().Get(arg_id).type_id();
  if (OperandDependence(context.sem_ir(), type_id) ==
      SemIR::ConstantDependence::Checked) {
    return true;
  }
  return context.types().Is<SemIR::FacetType>(type_id) &&
         OperandDependence(context.sem_ir(), arg_id) ==
             SemIR::ConstantDependence::Checked;
}

// A call to an imported C++ function whose argument is a value of a symbolic
// type that is not template-dependent, such as a checked generic's `x: T`, or
// is such a type, as the `T` of `Cpp.Twice(T, x)`, cannot be resolved by Clang
// until the type is known. As for a C++ template name applied to a symbolic
// argument (`PerformCallToNonFunction`), the call is deferred as a `CallAction`
// that each specific performs once its arguments' types are concrete
// (`ActionIsPerformable`); a type argument is wrapped in a `TemplateInst`, as
// there. Returns `None` if the call is not such a call.
static auto DeferCppCallOnSymbolicArgs(Context& context, SemIR::LocId loc_id,
                                       SemIR::InstId callee_id,
                                       llvm::ArrayRef<SemIR::InstId> arg_ids,
                                       bool is_desugared) -> SemIR::InstId {
  if (llvm::none_of(arg_ids,
                    [&](SemIR::InstId arg_id) {
                      return IsCheckedSymbolicCppArg(context, arg_id);
                    }) ||
      !std::holds_alternative<SemIR::CalleeCppOverloadSet>(
          GetCallee(context.sem_ir(), callee_id))) {
    return SemIR::InstId::None;
  }
  // A form-dependent argument, such as a reference to `x:? Fm`, has no form
  // that the call could take in a specific either, so the call is left to
  // `PerformCallHelper`, which reports that where the call is written. So is
  // a pack expansion argument, which a C++ function has no pack expansion
  // parameter to match.
  if (llvm::any_of(arg_ids, [&](SemIR::InstId arg_id) {
        return SemIR::GetExprCategory(context.sem_ir(), arg_id) ==
                   SemIR::ExprCategory::Dependent ||
               IsPackExpansionArg(context, arg_id);
      })) {
    return SemIR::InstId::None;
  }
  llvm::SmallVector<SemIR::InstId> inst_ids = {callee_id};
  for (auto arg_id : arg_ids) {
    auto arg = context.insts().Get(arg_id);
    if (IsCheckedSymbolicCppArg(context, arg_id) &&
        context.constant_values().Get(arg_id).is_symbolic() &&
        context.types().Is<SemIR::FacetType>(arg.type_id())) {
      inst_ids.push_back(AddInst(
          context, SemIR::LocId(arg_id),
          SemIR::TemplateInst{.type_id = arg.type_id(), .inst_id = arg_id}));
    } else {
      inst_ids.push_back(arg_id);
    }
  }
  return AddDependentActionSplice(
      context, loc_id,
      SemIR::CallAction{.type_id = SemIR::InstType::TypeId,
                        .inst_block_id = context.inst_blocks().Add(inst_ids),
                        .is_desugared = SemIR::BoolValue::From(is_desugared)},
      SemIR::TypeInstId::None);
}

auto PerformCall(Context& context, SemIR::LocId loc_id, SemIR::InstId callee_id,
                 llvm::ArrayRef<SemIR::InstId> arg_ids, bool is_desugared)
    -> SemIR::InstId {
  if (IsCallPerformable(context, callee_id, arg_ids)) {
    if (auto deferred_id = DeferCppCallOnSymbolicArgs(
            context, loc_id, callee_id, arg_ids, is_desugared);
        deferred_id.has_value()) {
      return deferred_id;
    }
    return PerformCallHelper(context, loc_id, callee_id, arg_ids, is_desugared);
  }

  // Packs are not template-dependent yet.
  for (auto arg_id : arg_ids) {
    if (IsPackExpansionArg(context, arg_id)) {
      context.TODO(arg_id,
                   "pack expansion argument in a template-dependent "
                   "call");
      return SemIR::ErrorInst::InstId;
    }
  }

  // Pack the callee and args into an inst block. This is an optimization to
  // avoid needing a Bundle in the `CallAction`.
  llvm::SmallVector<SemIR::InstId> inst_ids;
  inst_ids.reserve(1 + arg_ids.size());
  inst_ids.push_back(callee_id);
  inst_ids.append(arg_ids.begin(), arg_ids.end());
  auto inst_block_id = context.inst_blocks().Add(inst_ids);

  return HandleAction<SemIR::CallAction>(
      context, loc_id, SemIR::TypeInstId::None,
      {.type_id = SemIR::InstType::TypeId,
       .inst_block_id = inst_block_id,
       .is_desugared = SemIR::BoolValue::From(is_desugared)});
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::CallAction action) -> SemIR::InstId {
  auto inst_ids = context.inst_blocks().Get(action.inst_block_id);
  auto callee_id = inst_ids[0];
  auto arg_ids = inst_ids.slice(1);
  return PerformCallHelper(context, loc_id, callee_id, arg_ids,
                           action.is_desugared.ToBool());
}

}  // namespace Carbon::Check
