// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/member_access.h"

#include <optional>
#include <variant>

#include "llvm/ADT/STLExtras.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pointer_dereference.h"
#include "toolchain/check/structural_conformance.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/name_scope.h"
#include "toolchain/sem_ir/specific_interface.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Returns the index of the specified class element within the class's
// representation.
static auto GetClassElementIndex(Context& context, SemIR::InstId element_id)
    -> SemIR::ElementIndex {
  auto element_inst = context.insts().Get(element_id);
  if (auto field = element_inst.TryAs<SemIR::FieldDecl>()) {
    return context.fields().Get(field->field_id).index;
  }
  if (auto base = element_inst.TryAs<SemIR::BaseDecl>()) {
    return base->index;
  }
  CARBON_FATAL("Unexpected value {0} in class element name", element_inst);
}

// Returns whether `function_id` is an instance method: in other words, whether
// it has a `self` parameter (the first explicit parameter).
static auto IsInstanceMethod(const SemIR::File& sem_ir,
                             SemIR::FunctionId function_id) -> bool {
  const auto& function = sem_ir.functions().Get(function_id);
  return function.self_param_id.has_value();
}

// For callee functions which are instance methods, returns the `self_id` (which
// may be `None`). This may be an instance method either because it's a Carbon
// instance method or because it's a C++ overload set that might contain an
// instance method.
static auto GetSelfIfInstanceMethod(const SemIR::File& sem_ir,
                                    const SemIR::Callee& callee)
    -> std::optional<SemIR::InstId> {
  CARBON_KIND_SWITCH(callee) {
    case CARBON_KIND(SemIR::CalleeFunction fn): {
      if (IsInstanceMethod(sem_ir, fn.function_id)) {
        return fn.self_id;
      }
      return std::nullopt;
    }
    case CARBON_KIND(SemIR::CalleeCppOverloadSet overload): {
      // For now, treat all C++ overload sets as potentially containing instance
      // methods. Overload resolution will handle the case where we actually
      // found a static method.
      // TODO: Consider returning `None` if there are no non-instance methods
      // in the overload set. This would cause us to reject
      // `instance.(Class.StaticMethod)()` like we do in pure Carbon code.
      return overload.self_id;
    }
    case CARBON_KIND(SemIR::CalleeCppFunctionPointer _): {
      // We model a function pointer callee as a method, but it can't be
      // accessed via instance binding, so for this purpose it's not an instance
      // method.
      return std::nullopt;
    }

    case CARBON_KIND(SemIR::CalleeOverloadSet overload): {
      // Every member of a 0.1 set agrees on whether it has `self`
      // (docs/design/functions_overloading.md, "0.1 limits", (x)), so the first
      // member decides whether the set binds a receiver.
      const auto& overload_set =
          sem_ir.overload_sets().Get(overload.overload_set_id);
      for (auto member_decl_id : overload_set.member_decl_ids) {
        if (IsInstanceMethod(sem_ir,
                             sem_ir.insts()
                                 .GetAs<SemIR::FunctionDecl>(member_decl_id)
                                 .function_id)) {
          return overload.self_id;
        }
      }
      return std::nullopt;
    }
    case CARBON_KIND(SemIR::CalleeError _): {
      return std::nullopt;
    }
    case CARBON_KIND(SemIR::CalleeNonFunction _): {
      return std::nullopt;
    }
  }
}

// Return whether `type_id`, the type of an associated entity, is for an
// instance member (currently true only for instance methods).
static auto IsInstanceType(Context& context, SemIR::TypeId type_id) -> bool {
  if (auto function_type =
          context.types().TryGetAs<SemIR::FunctionType>(type_id)) {
    return IsInstanceMethod(context.sem_ir(), function_type->function_id);
  }
  return false;
}

auto GetHighestAllowedAccess(Context& context,
                             SemIR::ConstantId name_scope_const_id)
    -> SemIR::AccessKind {
  SemIR::NameScopeId access_context_scope_id = context.access_context();
  if (!access_context_scope_id.has_value()) {
    return SemIR::AccessKind::Public;
  }

  // TODO: Support other types.
  auto class_id = SemIR::ClassId::None;
  auto type_id =
      context.constant_values().GetInst(name_scope_const_id).type_id();
  if (auto class_type =
          context.constant_values().TryGetInstAs<SemIR::ClassType>(
              name_scope_const_id)) {
    class_id = class_type->class_id;
  } else if (auto param_class_type =
                 context.types()
                     .GetAsInst(type_id)
                     .TryAs<SemIR::ParameterizedClassType>()) {
    class_id = param_class_type->class_id;
  }

  if (class_id.has_value()) {
    const auto& class_info = context.classes().Get(class_id);

    // Check if private access is allowed.
    while (access_context_scope_id.has_value()) {
      if (class_info.scope_id == access_context_scope_id ||
          access_context_scope_id ==
              SemIR::NameScopeId::AllowHighestAccessLevel) {
        return SemIR::AccessKind::Private;
      }
      auto& access_context_scope =
          context.name_scopes().Get(access_context_scope_id);
      auto access_const_id =
          context.constant_values().Get(access_context_scope.inst_id());
      if (class_info.friend_scopes.Lookup(access_const_id)) {
        return SemIR::AccessKind::Private;
      }

      const auto& scope = context.name_scopes().Get(access_context_scope_id);
      access_context_scope_id = scope.parent_scope_id();
    }

    // Check if protected access is allowed.
    access_context_scope_id = context.access_context();
    const auto& scope = context.name_scopes().Get(access_context_scope_id);
    for (auto extended_scope_id : scope.extended_scopes()) {
      auto const_id = context.constant_values().Get(extended_scope_id);
      if (const_id == name_scope_const_id) {
        return SemIR::AccessKind::Protected;
      }

      // TODO: also check indirectly-extended scopes, as well as extended
      // scopes of parent scopes of the access context.
    }
  }

  return SemIR::AccessKind::Public;
}

// Returns whether `scope` is a scope for which impl lookup should be performed
// if we find an associated entity.
static auto ScopeNeedsImplLookup(Context& context,
                                 SemIR::ConstantId name_scope_const_id)
    -> bool {
  SemIR::InstId inst_id =
      context.constant_values().GetInstId(name_scope_const_id);
  CARBON_CHECK(inst_id.has_value());

  if (context.insts().Is<SemIR::Namespace>(inst_id)) {
    // Don't perform impl lookup if an associated entity is named as a namespace
    // member.
    // TODO: This case is not yet listed in the design.
    return false;
  }

  auto type_id = context.types().GetTypeIdForTypeInstId(inst_id);
  // Don't perform impl lookup if an associated entity is named as a member of
  // a constrained facet type.
  //
  // Any other kind of scope is assumed to be a type that implements the
  // interface containing the associated entity, and impl lookup is performed.
  return !context.types().IsConstrainedFacetType(type_id);
}

static auto AccessMemberOfImplWitness(
    Context& context, SemIR::LocId loc_id, SemIR::InstId witness_id,
    SemIR::SpecificId interface_with_self_specific_id, SemIR::InstId member_id,
    SemIR::BundleId<SemIR::RewriteTarget::Args> rewrite_bundle_id)
    -> SemIR::InstId {
  auto member_value_id = context.constant_values().GetConstantInstId(member_id);
  if (!member_value_id.has_value()) {
    if (member_value_id != SemIR::ErrorInst::InstId) {
      context.TODO(member_id, "non-constant associated entity");
    }
    return SemIR::ErrorInst::InstId;
  }

  auto assoc_entity =
      context.insts().TryGetAs<SemIR::AssociatedEntity>(member_value_id);
  if (!assoc_entity) {
    context.TODO(member_id, "unexpected value for associated entity");
    return SemIR::ErrorInst::InstId;
  }

  // Substitute the interface specific and `Self` type into the type of the
  // associated entity to find the type of the member access.
  LoadImportRef(context, assoc_entity->decl_id);
  auto assoc_type_id = GetTypeForSpecificAssociatedEntity(
      context, interface_with_self_specific_id, assoc_entity->decl_id);

  if (rewrite_bundle_id.has_value()) {
    return GetOrAddInst<SemIR::RewriteTarget>(context, loc_id,
                                              {.type_id = assoc_type_id,
                                               .args_id = rewrite_bundle_id,
                                               .index = assoc_entity->index});
  }

  return GetOrAddInst<SemIR::ImplWitnessAccess>(context, loc_id,
                                                {.type_id = assoc_type_id,
                                                 .witness_id = witness_id,
                                                 .index = assoc_entity->index});
}

// For an impl lookup query with a single interface in it, we can convert the
// result to a single witness InstId.
//
// This CHECKs that the result (and thus the query) was a single interface. This
// generally only makes sense in member access, where the lookup query's
// interface is found through name lookup, and we don't have an arbitrary
// `FacetType`.
static auto GetWitnessFromSingleImplLookupResult(
    Context& context, SemIR::InstBlockIdOrError lookup_result)
    -> SemIR::InstId {
  auto witness_id = SemIR::InstId::None;
  if (lookup_result.has_error_value()) {
    witness_id = SemIR::ErrorInst::InstId;
  } else {
    auto witnesses = context.inst_blocks().Get(lookup_result.inst_block_id());
    CARBON_CHECK(witnesses.size() == 1);
    witness_id = witnesses[0];
  }
  return witness_id;
}

// Looks up the witness that `type_const_id` implements `specific_interface`.
// Returns `None` if it doesn't, and `ErrorInst::InstId` on error.
static auto LookupSingleImplWitness(Context& context, SemIR::LocId loc_id,
                                    SemIR::ConstantId type_const_id,
                                    SemIR::SpecificInterface specific_interface,
                                    bool diagnose = true) -> SemIR::InstId {
  // TODO: Avoid forming and then immediately decomposing a `FacetType` here.
  auto interface_type_id = GetInterfaceType(
      context, specific_interface.interface_id, specific_interface.specific_id);
  // A non-diagnosing lookup (an overload probe or the structural check) must
  // not emit through the witness lookup either.
  auto lookup_result =
      LookupImplWitness(context, loc_id, type_const_id,
                        interface_type_id.AsConstantId(), diagnose);
  if (!lookup_result.has_value()) {
    return SemIR::InstId::None;
  }
  return GetWitnessFromSingleImplLookupResult(context, lookup_result);
}

// Accesses the associated entity `member_id` through `witness_id`, which is a
// witness that `type_inst_id` implements `specific_interface`.
static auto AccessMemberOfImplWitnessForType(
    Context& context, SemIR::LocId loc_id, SemIR::TypeInstId type_inst_id,
    SemIR::SpecificInterface specific_interface, SemIR::InstId witness_id,
    SemIR::InstId member_id,
    SemIR::BundleId<SemIR::RewriteTarget::Args> rewrite_bundle_id)
    -> SemIR::InstId {
  auto self_facet = GetConstantFacetValueForTypeAndInterface(
      context, type_inst_id, specific_interface, witness_id);
  const auto& interface =
      context.interfaces().Get(specific_interface.interface_id);
  auto interface_with_self_specific_id = MakeSpecificWithInnerSelf(
      context, loc_id, interface.generic_id, interface.generic_with_self_id,
      specific_interface.specific_id, self_facet);
  return AccessMemberOfImplWitness(context, loc_id, witness_id,
                                   interface_with_self_specific_id, member_id,
                                   rewrite_bundle_id);
}

// Looks up the associated entity by name and accesses it through the selected
// witness. Returns `None` if the interface is incomplete or the member is
// missing.
static auto AccessNamedMemberOfImplWitness(
    Context& context, SemIR::LocId loc_id, SemIR::TypeInstId type_inst_id,
    SemIR::SpecificInterface specific_interface, SemIR::InstId witness_id,
    SemIR::NameId name_id) -> SemIR::InstId {
  const auto& interface =
      context.interfaces().Get(specific_interface.interface_id);
  if (!interface.is_complete()) {
    return SemIR::InstId::None;
  }

  auto lookup_result = LookupNameInExactScope(
      context, loc_id, name_id, interface.scope_with_self_id,
      context.name_scopes().Get(interface.scope_with_self_id));
  if (!lookup_result.is_found()) {
    return SemIR::InstId::None;
  }

  return AccessMemberOfImplWitnessForType(
      context, loc_id, type_inst_id, specific_interface, witness_id,
      lookup_result.target_inst_id(),
      /*rewrite_bundle_id=*/SemIR::BundleId<SemIR::RewriteTarget::Args>::None);
}

auto GetAssociatedFunction(Context& context, SemIR::LocId loc_id,
                           SemIR::TypeInstId type_inst_id,
                           SemIR::SpecificInterface specific_interface,
                           SemIR::NameId assoc_fn_name_id)
    -> std::optional<SemIR::FunctionId> {
  auto witness_id = LookupSingleImplWitness(
      context, loc_id, context.constant_values().Get(type_inst_id),
      specific_interface);
  if (!witness_id.has_value()) {
    return SemIR::FunctionId::None;
  }

  auto member_id = AccessNamedMemberOfImplWitness(context, loc_id, type_inst_id,
                                                  specific_interface,
                                                  witness_id, assoc_fn_name_id);
  if (!member_id.has_value()) {
    return SemIR::FunctionId::None;
  }
  auto callee = SemIR::GetCallee(context.sem_ir(), member_id);
  if (std::holds_alternative<SemIR::CalleeError>(callee)) {
    return std::nullopt;
  }

  // With a symbolic witness the access isn't evaluated, and `GetCallee` finds
  // the interface's own function through the access's type. Anything that
  // isn't a function, such as an associated constant, gives `None`.
  auto* fn = std::get_if<SemIR::CalleeFunction>(&callee);
  return fn ? fn->function_id : SemIR::FunctionId::None;
}

// Extract the member selected by impl lookup, or diagnose the missing impl.
static auto FinishImplAccess(Context& context, SemIR::LocId loc_id,
                             SemIR::TypeId self_type_id,
                             SemIR::SpecificInterface specific_interface,
                             SemIR::InstId witness_id, SemIR::InstId member_id,
                             bool rewrite_target, bool diagnose,
                             Diagnoser missing_impl_diagnostic = nullptr)
    -> SemIR::InstId {
  if (!witness_id.has_value()) {
    if (diagnose) {
      auto interface_type_id =
          GetInterfaceType(context, specific_interface.interface_id,
                           specific_interface.specific_id);
      if (missing_impl_diagnostic) {
        auto diag = missing_impl_diagnostic();
        diag.Emit();
      } else {
        // TODO: Pass in the expression whose type we are printing.
        CARBON_DIAGNOSTIC(MissingImplInMemberAccess, Error,
                          "cannot access member of interface {0} in type {1} "
                          "that does not implement that interface",
                          SemIR::TypeId, SemIR::TypeId);
        context.emitter().Emit(loc_id, MissingImplInMemberAccess,
                               interface_type_id, self_type_id);
      }
    }
    return SemIR::ErrorInst::InstId;
  }

  auto rewrite_bundle_id = SemIR::BundleId<SemIR::RewriteTarget::Args>::None;
  if (rewrite_target) {
    // This is a lookup of a member through `.Self`. We already performed name
    // lookup to see that it's a member of the `specific_interface`. We don't
    // need an actual witness for RewriteTarget, and in particular want to avoid
    // evaluation changing the shape of the RewriteTarget at all.
    rewrite_bundle_id =
        context.bundles().AddCanonical<SemIR::RewriteTarget::Args>({
            .query_self_inst_id = context.constant_values().GetInstId(
                GetCanonicalQuerySelfForLookupImplWitness(
                    context, self_type_id.AsConstantId())),
            .query_specific_interface_id =
                context.specific_interfaces().Add(specific_interface),
        });
  }

  return AccessMemberOfImplWitnessForType(
      context, loc_id, context.types().GetTypeInstId(self_type_id),
      specific_interface, witness_id, member_id, rewrite_bundle_id);
}

// Performs impl lookup for a member name expression.
static auto PerformImplAccess(Context& context, SemIR::LocId loc_id,
                              SemIR::ConstantId type_const_id,
                              SemIR::AssociatedEntityType assoc_type,
                              SemIR::InstId member_id, bool rewrite_target,
                              bool diagnose) -> SemIR::InstId {
  auto self_type_id = context.types().GetTypeIdForTypeConstantId(type_const_id);
  auto specific_interface = assoc_type.GetSpecificInterface();
  auto witness_id = LookupSingleImplWitness(context, loc_id, type_const_id,
                                            specific_interface, diagnose);
  return FinishImplAccess(context, loc_id, self_type_id, specific_interface,
                          witness_id, member_id, rewrite_target, diagnose);
}

// For a method of a concrete const T, prefer the exact impl. Otherwise
// use a Carbon impl for T and bind the original qualified receiver to self.
static auto PerformInstanceImplAccess(
    Context& context, SemIR::LocId loc_id, SemIR::ConstantId type_const_id,
    SemIR::SpecificInterface specific_interface, SemIR::InstId member_id,
    bool diagnose, Diagnoser missing_impl_diagnostic) -> SemIR::InstId {
  auto self_type_id = context.types().GetTypeIdForTypeConstantId(type_const_id);
  auto witness_id = LookupSingleImplWitness(context, loc_id, type_const_id,
                                            specific_interface, diagnose);
  if (!witness_id.has_value() && type_const_id.is_concrete()) {
    auto qualified = context.types().TryGetAs<SemIR::ConstType>(self_type_id);
    if (qualified && GetInterfaceType(context, specific_interface.interface_id,
                                      specific_interface.specific_id)
                         .AsConstantId()
                         .is_concrete()) {
      auto inner_id =
          context.types().GetTypeIdForTypeInstId(qualified->inner_id);
      auto inner_witness_id =
          LookupSingleImplWitness(context, loc_id, inner_id.AsConstantId(),
                                  specific_interface, diagnose);
      if (inner_witness_id == SemIR::ErrorInst::InstId) {
        return inner_witness_id;
      }
      // A synthesized witness can represent C++ overload resolution on a
      // mutable object. Only a declared Carbon impl can supply its method
      // here. Clang already considered the qualified operands above.
      if (inner_witness_id.has_value() &&
          context.insts().Is<SemIR::ImplWitness>(
              context.constant_values().GetConstantInstId(inner_witness_id))) {
        // A later impl for const T would change the selected method.
        SemIR::LookupImplWitness query = {
            .type_id =
                GetSingletonType(context, SemIR::WitnessType::TypeInstId),
            .query_self_inst_id = context.types().GetTypeInstId(self_type_id),
            .query_specific_interface_id =
                context.specific_interfaces().Add(specific_interface)};
        context.poisoned_concrete_impl_lookup_queries().push_back(
            {.loc_id = loc_id,
             .query = query,
             .witness_id = SemIR::ConstantId::None});
        self_type_id = inner_id;
        witness_id = inner_witness_id;
      }
    }
  }
  return FinishImplAccess(context, loc_id, self_type_id, specific_interface,
                          witness_id, member_id, /*rewrite_target=*/false,
                          diagnose, missing_impl_diagnostic);
}

namespace {
// A requirement `fn` of a `template constraint`, as named by a member access.
struct StructuralRequirementRef {
  // The requirement function.
  const SemIR::Function* function;
  // The template constraint declaring it.
  SemIR::NamedConstraintId named_constraint_id;
  // The requirement's enclosing specific: the constraint-with-self specific,
  // whose last argument is `Self`. `None` for a requirement named with no self
  // type, which has a `StructuralRequirementType`.
  SemIR::SpecificId with_self_specific_id;
  // For a requirement named with no self type, the constraint's specific
  // without `Self`, from its `StructuralRequirementType`.
  SemIR::SpecificId without_self_specific_id = SemIR::SpecificId::None;
};
}  // namespace

// Returns the requirement `fn` of a `template constraint` that `member_id`
// names, or `nullopt` if it names anything else.
static auto GetStructuralRequirementRef(Context& context,
                                        SemIR::InstId member_id)
    -> std::optional<StructuralRequirementRef> {
  if (auto requirement_type =
          context.types().TryGetAs<SemIR::StructuralRequirementType>(
              context.insts().Get(member_id).type_id())) {
    return StructuralRequirementRef{
        .function = &context.functions().Get(requirement_type->function_id),
        .named_constraint_id = GetStructuralRequirementConstraint(
            context, requirement_type->function_id),
        .with_self_specific_id = SemIR::SpecificId::None,
        .without_self_specific_id = requirement_type->specific_id};
  }
  auto callee = SemIR::GetCallee(context.sem_ir(), member_id);
  auto* callee_fn = std::get_if<SemIR::CalleeFunction>(&callee);
  if (!callee_fn) {
    return std::nullopt;
  }
  auto named_constraint_id =
      GetStructuralRequirementConstraint(context, callee_fn->function_id);
  if (!named_constraint_id.has_value()) {
    return std::nullopt;
  }
  return StructuralRequirementRef{
      .function = &context.functions().Get(callee_fn->function_id),
      .named_constraint_id = named_constraint_id,
      .with_self_specific_id = callee_fn->enclosing_specific_id};
}

// The member-access lookup, without the structural redirect of
// `LookupMemberNameInTypeScopes`.
static auto LookupMemberNameInTypeScopesImpl(
    Context& context, SemIR::LocId loc_id, SemIR::InstId base_id,
    SemIR::NameId name_id, SemIR::ConstantId name_scope_const_id,
    llvm::ArrayRef<LookupScope> lookup_scopes, bool lookup_in_type_of_base,
    bool required, bool rewrite_target, std::optional<AccessInfo> access_info,
    bool diagnose, MemberLookupInfo* out_info) -> SemIR::InstId {
  LookupResult result = LookupQualifiedName(
      context, loc_id, name_id, lookup_scopes, required, access_info, diagnose);

  if (out_info) {
    *out_info = {
        .found =
            result.scope_result.is_found() &&
            result.scope_result.target_inst_id() != SemIR::ErrorInst::InstId,
        .found_but_prohibited = result.prohibited_access_kind.has_value(),
        .access_kind = result.prohibited_access_kind.value_or(
            result.scope_result.access_kind())};
  }
  if (!result.scope_result.is_found()) {
    return SemIR::ErrorInst::InstId;
  }

  if (!TryGetLookupResultInCurrentScope(context, loc_id, name_id, result)) {
    return SemIR::ErrorInst::InstId;
  }

  // A requirement `fn` of a `template constraint` named with no self type
  // (`HasN.N`) is a value of a concrete type, not a function of the
  // constraint's `Self`.
  if (auto requirement_name_id = MakeStructuralRequirementName(
          context, loc_id, name_id, result.scope_result.target_inst_id(),
          result.specific_id);
      requirement_name_id.has_value()) {
    return requirement_name_id;
  }

  // TODO: Find a way to use `WrapInstForSpecific` here.
  auto type_id =
      SemIR::GetTypeOfInstInSpecific(context.sem_ir(), result.specific_id,
                                     result.scope_result.target_inst_id());
  CARBON_CHECK(type_id.has_value(), "Missing type for member {0}",
               context.insts().Get(result.scope_result.target_inst_id()));

  // If the named entity has a constant value that depends on its specific,
  // store the specific too. A `WrapperBinding` member is itself not a constant
  // (it binds a value-category result), but the value it binds can be a
  // symbolic constant of the scope's generic; the specific applies to that
  // bound value. Without capturing it here the specific would be lost:
  // consumers of the `NameRef` (in particular lowering's binding peek-through)
  // only know the enclosing function's specific, not this scope's.
  if (result.specific_id.has_value()) {
    auto target_inst_id = result.scope_result.target_inst_id();
    auto specific_value_id = SemIR::InstId::None;
    if (context.constant_values().Get(target_inst_id).is_symbolic()) {
      specific_value_id = target_inst_id;
    } else if (auto wrapper = context.insts().TryGetAs<SemIR::WrapperBinding>(
                   target_inst_id);
               wrapper && wrapper->value_id.has_value() &&
               context.constant_values().Get(wrapper->value_id).is_symbolic()) {
      specific_value_id = wrapper->value_id;
    }
    if (specific_value_id.has_value()) {
      auto use_id = GetOrAddInst<SemIR::SpecificConstant>(
          context, loc_id,
          {.type_id = type_id,
           .inst_id = specific_value_id,
           .specific_id = result.specific_id});
      AddAliasUseCheckToCurrentGeneric(context, loc_id, specific_value_id,
                                       use_id);
      result.scope_result = SemIR::ScopeLookupResult::MakeFound(
          use_id, SemIR::AccessKind::Public);
    }
  }

  // TODO: Use a different kind of instruction that also references the
  // `base_id` so that `SemIR` consumers can find it.
  auto member_id = GetOrAddInst<SemIR::NameRef>(
      context, loc_id,
      {.type_id = type_id,
       .name_id = name_id,
       .value_id = result.scope_result.target_inst_id()});

  // If member name lookup finds an associated entity name, and the scope is not
  // a facet type, perform impl lookup.
  //
  // TODO: We need to do this as part of searching extended scopes, because a
  // lookup that finds an associated entity and also finds the corresponding
  // impl member is not supposed to be treated as ambiguous.
  if (auto assoc_type =
          context.types().TryGetAs<SemIR::AssociatedEntityType>(type_id)) {
    if (lookup_in_type_of_base) {
      auto base_type_id = context.insts().Get(base_id).type_id();
      member_id = PerformImplAccess(
          context, loc_id, context.types().GetConstantId(base_type_id),
          *assoc_type, member_id, rewrite_target, diagnose);
    } else if (ScopeNeedsImplLookup(context, name_scope_const_id)) {
      // Handles `T.F` where `T` is a type extending an interface containing
      // `F`.
      member_id =
          PerformImplAccess(context, loc_id, name_scope_const_id, *assoc_type,
                            member_id, rewrite_target, diagnose);
    }
  }

  return member_id;
}

auto LookupMemberNameInTypeScopes(Context& context, SemIR::LocId loc_id,
                                  SemIR::InstId base_id, SemIR::NameId name_id,
                                  SemIR::ConstantId name_scope_const_id,
                                  llvm::ArrayRef<LookupScope> lookup_scopes,
                                  bool lookup_in_type_of_base, bool required,
                                  std::optional<AccessInfo> access_info,
                                  bool diagnose, MemberLookupInfo* out_info)
    -> SemIR::InstId {
  auto member_id = LookupMemberNameInTypeScopesImpl(
      context, loc_id, base_id, name_id, name_scope_const_id, lookup_scopes,
      lookup_in_type_of_base, required, /*rewrite_target=*/false, access_info,
      diagnose, out_info);

  // A requirement `fn` of a `template constraint` found for a CONCRETE self --
  // `T.Make` once a template's `T` is the facet value of a class `C`, or
  // `(C as HasMake).Make` -- names the self type's own member: the type's
  // member set is the structural witness, as an impl's members are an
  // interface's (the impl lookup above). The self's conversion to the
  // constraint already ran the structural check. A symbolic self keeps the
  // requirement: a template's dependent access is an action replayed with the
  // concrete self, and a checked binding of a template constraint is rejected.
  // A self whose own scopes find only the requirement again (its class extends
  // an interface whose `extend require` names the constraint) also keeps it:
  // such a self does not satisfy the constraint (`CheckRequirementFunction`),
  // and a requirement is never called
  // (`CheckCalleeIsNotStructuralRequirement`).
  auto requirement = GetStructuralRequirementRef(context, member_id);
  if (!requirement || !requirement->with_self_specific_id.has_value()) {
    return member_id;
  }
  auto with_self_args = context.inst_blocks().Get(
      context.specifics().Get(requirement->with_self_specific_id).args_id);
  auto self_const_id = context.constant_values().Get(with_self_args.back());
  if (!self_const_id.is_concrete()) {
    return member_id;
  }
  auto self_type_const_id =
      GetCanonicalQuerySelfForLookupImplWitness(context, self_const_id);
  if (self_type_const_id == SemIR::ErrorInst::ConstantId) {
    return SemIR::ErrorInst::InstId;
  }
  llvm::SmallVector<LookupScope> self_lookup_scopes;
  if (!AppendLookupScopesForConstant(
          context, loc_id, self_type_const_id, self_type_const_id,
          /*extended_scope=*/false, &self_lookup_scopes)) {
    // Only a name scope has members, so such a self never satisfied the
    // constraint (`FindStructuralMember`); keep the requirement.
    return member_id;
  }
  if (access_info) {
    access_info = {.constant_id = self_type_const_id,
                   .highest_allowed_access =
                       GetHighestAllowedAccess(context, self_type_const_id)};
  }
  return LookupMemberNameInTypeScopesImpl(
      context, loc_id, base_id, requirement->function->name_id,
      self_type_const_id, self_lookup_scopes,
      /*lookup_in_type_of_base=*/false, required, /*rewrite_target=*/false,
      access_info, diagnose, out_info);
}

// Performs a member name lookup into the specified scope, including performing
// impl lookup if necessary. If the scope result is `None`, assume an error has
// already been diagnosed, and return `ErrorInst`.
static auto LookupMemberNameInScope(Context& context, SemIR::LocId loc_id,
                                    SemIR::InstId base_id,
                                    SemIR::NameId name_id,
                                    SemIR::ConstantId name_scope_const_id,
                                    llvm::ArrayRef<LookupScope> lookup_scopes,
                                    bool lookup_in_type_of_base, bool required,
                                    bool rewrite_target) -> SemIR::InstId {
  AccessInfo access_info = {
      .constant_id = name_scope_const_id,
      .highest_allowed_access =
          GetHighestAllowedAccess(context, name_scope_const_id),
  };
  if (rewrite_target) {
    // The scope is that of `.Self`, which is symbolic, so there is no
    // structural redirect to apply.
    return LookupMemberNameInTypeScopesImpl(
        context, loc_id, base_id, name_id, name_scope_const_id, lookup_scopes,
        lookup_in_type_of_base, required, rewrite_target, access_info,
        /*diagnose=*/true, /*out_info=*/nullptr);
  }
  return LookupMemberNameInTypeScopes(
      context, loc_id, base_id, name_id, name_scope_const_id, lookup_scopes,
      lookup_in_type_of_base, required, access_info, /*diagnose=*/true);
}

// Returns whether `member_id` is an unbound instance method whose `self`
// parameter is a `var` pattern, as in `fn F(var self)`.
static auto TakesVarSelf(Context& context, SemIR::InstId member_id) -> bool {
  auto callee = SemIR::GetCallee(context.sem_ir(), member_id);
  auto* fn = std::get_if<SemIR::CalleeFunction>(&callee);
  if (!fn || fn->self_id.has_value() ||
      !IsInstanceMethod(context.sem_ir(), fn->function_id)) {
    return false;
  }
  auto pattern_id = context.functions().Get(fn->function_id).self_param_id;
  while (pattern_id.has_value()) {
    if (auto const_inst_id =
            context.constant_values().GetConstantInstId(pattern_id);
        const_inst_id.has_value()) {
      pattern_id = const_inst_id;
    }
    auto inst = context.insts().Get(pattern_id);
    if (inst.Is<SemIR::AnyVarPattern>()) {
      return true;
    }
    if (auto binding = inst.TryAs<SemIR::WrapperBindingPattern>()) {
      pattern_id = binding->subpattern_id;
    } else {
      return false;
    }
  }
  return false;
}

// Performs the instance binding step in member access. If the found member is a
// field, forms a class member access. If the found member is an instance
// method, forms a bound method. Otherwise, the member is returned unchanged.
static auto PerformInstanceBinding(Context& context, SemIR::LocId loc_id,
                                   SemIR::InstId base_id,
                                   SemIR::InstId member_id) -> SemIR::InstId {
  // If the member is a function, check whether it's an instance method.
  if (auto self_id = GetSelfIfInstanceMethod(
          context.sem_ir(), SemIR::GetCallee(context.sem_ir(), member_id))) {
    if (self_id->has_value()) {
      // Found an already-bound method.
      return member_id;
    }

    return GetOrAddInst<SemIR::BoundMethod>(
        context, loc_id,
        {.type_id =
             GetSingletonType(context, SemIR::BoundMethodType::TypeInstId),
         .object_id = base_id,
         .function_decl_id = member_id});
  }

  // Otherwise, if it's a field, form a class element access.
  if (auto unbound_element_type =
          context.types().TryGetAs<SemIR::UnboundElementType>(
              context.insts().Get(member_id).type_id())) {
    auto base_type_id = context.insts().Get(base_id).type_id();
    auto [unqualified_base_type_id, qualifiers] =
        context.types().GetUnqualifiedTypeAndQualifiers(base_type_id);

    // Convert the base to the type of the element if necessary.
    auto element_class_type_id =
        GetQualifiedType(context,
                         context.types().GetTypeIdForTypeInstId(
                             unbound_element_type->class_type_inst_id),
                         qualifiers);
    base_id = ConvertToValueOrRefOfType(context, loc_id, base_id,
                                        element_class_type_id);

    // Find the specified element, which could be either a field or a base
    // class, and build an element access expression.
    auto element_id = context.constant_values().GetConstantInstId(member_id);
    CARBON_CHECK(element_id.has_value(),
                 "Non-constant value {0} of unbound element type",
                 context.insts().Get(member_id));
    auto index = GetClassElementIndex(context, element_id);
    // Only propagate the `partial` qualifier to the `base` field.
    if (!context.insts().Is<SemIR::BaseDecl>(element_id)) {
      qualifiers.Remove(SemIR::TypeQualifiers::Partial);
    }
    auto access_type_id =
        GetQualifiedType(context,
                         context.types().GetTypeIdForTypeInstId(
                             unbound_element_type->element_type_inst_id),
                         qualifiers);
    auto access_id = GetOrAddInst<SemIR::ClassElementAccess>(
        context, loc_id,
        {.type_id = access_type_id, .base_id = base_id, .index = index});
    if (SemIR::GetExprCategory(context.sem_ir(), base_id) ==
            SemIR::ExprCategory::Value &&
        SemIR::GetExprCategory(context.sem_ir(), access_id) !=
            SemIR::ExprCategory::Value) {
      // Class element access on a value expression produces an ephemeral
      // reference if the class's value representation is a pointer to the
      // object representation. Add a value acquisition in that case so that the
      // expression category of the result matches the expression category
      // of the base.
      access_id = ConvertToValueExpr(context, access_id);
    }
    return access_id;
  }

  // Not an instance member: no instance binding.
  return member_id;
}

auto BindSelectedWitnessMethod(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId object_id,
                               SemIR::SpecificInterface specific_interface,
                               SemIR::InstId witness_id, SemIR::NameId name_id)
    -> SemIR::InstId {
  auto type_id = context.insts().Get(object_id).type_id();
  auto member_id = AccessNamedMemberOfImplWitness(
      context, loc_id, context.types().GetTypeInstId(type_id),
      specific_interface, witness_id, name_id);
  if (!member_id.has_value()) {
    const auto& interface =
        context.interfaces().Get(specific_interface.interface_id);
    if (!interface.is_complete()) {
      context.TODO(loc_id, "incomplete interface for generated witness method");
    } else {
      context.TODO(loc_id, "missing operation for generated witness method");
    }
    return SemIR::ErrorInst::InstId;
  }
  if (member_id == SemIR::ErrorInst::InstId) {
    return member_id;
  }
  // Bind the access itself so the call retains the implementation's specific.
  return PerformInstanceBinding(context, loc_id, object_id, member_id);
}

// Validates that the index (required to be an IntValue) is valid within the
// tuple size. Returns the index on success, or nullptr on failure.
static auto ValidateTupleIndex(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId operand_inst_id,
                               SemIR::IntValue index_inst, int size)
    -> std::optional<llvm::APInt> {
  llvm::APInt index_val = context.ints().Get(index_inst.int_id);
  if (index_val.uge(size)) {
    CARBON_DIAGNOSTIC(TupleIndexOutOfBounds, Error,
                      "tuple element index `{0}` is past the end of type {1}",
                      TypedInt, TypeOfInstId);
    context.emitter().Emit(loc_id, TupleIndexOutOfBounds,
                           {.type = index_inst.type_id, .value = index_val},
                           operand_inst_id);
    return std::nullopt;
  }
  return index_val;
}

auto BuildRewriteTarget(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId period_self_id, SemIR::NameId name_id)
    -> SemIR::InstId {
  auto base_id = period_self_id;
  auto base_type_id = context.insts().Get(base_id).type_id();

  if (!RequireCompleteType(context, base_type_id, SemIR::LocId(base_id), [&] {
        CARBON_DIAGNOSTIC(IncompleteTypeInRewriteTarget, Error,
                          "rewrite constraint for incomplete type {0}",
                          TypeOfInstId);
        return context.emitter().Build(base_id, IncompleteTypeInRewriteTarget,
                                       base_id);
      })) {
    return SemIR::ErrorInst::InstId;
  }

  // Perform lookup into the facet type of `.Self`.
  llvm::SmallVector<LookupScope> lookup_scopes;
  auto base_const_id = context.constant_values().Get(base_id);
  AppendLookupScopesForConstant(context, loc_id, base_type_id.AsConstantId(),
                                base_const_id, /*extended_scope=*/false,
                                &lookup_scopes);
  // The name scope constant needs to be a type, but is currently a
  // FacetType, so perform `as type` to get a FacetAccessType.
  auto base_as_type = ExprAsType(context, loc_id, base_id);
  return LookupMemberNameInScope(context, loc_id, base_id, name_id,
                                 base_as_type.type_id.AsConstantId(),
                                 lookup_scopes,
                                 /*lookup_in_type_of_base=*/false,
                                 /*required=*/true, /*rewrite_target=*/true);
}

auto PerformMemberAccess(Context& context, SemIR::LocId loc_id,
                         SemIR::InstId base_id, SemIR::NameId name_id,
                         bool required) -> SemIR::InstId {
  // TODO: Member access for dependent member names is supposed to perform a
  // lookup in both the template definition context and the template
  // instantiation context, and reject if both succeed but find different
  // things.
  if (required) {
    return HandleAction<SemIR::AccessMemberAction>(
        context, loc_id, SemIR::TypeInstId::None,
        {.type_id = SemIR::InstType::TypeId,
         .base_id = base_id,
         .name_id = name_id});
  } else {
    return HandleAction<SemIR::AccessOptionalMemberAction>(
        context, loc_id, SemIR::TypeInstId::None,
        {.type_id = SemIR::InstType::TypeId,
         .base_id = base_id,
         .name_id = name_id});
  }
}

// Common logic for `AccessMemberAction` and `AccessOptionalMemberAction`.
static auto PerformActionHelper(Context& context, SemIR::LocId loc_id,
                                SemIR::InstId base_id, SemIR::NameId name_id,
                                bool required) -> SemIR::InstId {
  // Unwrap the facet value in `base_id` if possible.
  if (auto facet = TryGetCanonicalFacet(context.sem_ir(), base_id);
      facet.has_value()) {
    base_id = facet;
  }

  // If the base is a name scope, such as a class or namespace, perform lookup
  // into that scope.
  if (auto base_const_id = context.constant_values().Get(base_id);
      base_const_id.is_constant()) {
    llvm::SmallVector<LookupScope> lookup_scopes;
    if (AppendLookupScopesForConstant(context, loc_id, base_const_id,
                                      base_const_id, /*extended_scope=*/false,
                                      &lookup_scopes)) {
      return LookupMemberNameInScope(
          context, loc_id, base_id, name_id, base_const_id, lookup_scopes,
          /*lookup_in_type_of_base=*/false, required, /*rewrite_target=*/false);
    }

    // If the base is a facet (a symbolic name scope), perform lookup into its
    // facet type.
    //
    // TODO: According to the design, this should just lookup directly in the
    // `base_id` (as part the class case above), as the `base_id` facet should
    // have member names that directly name members of the `impl`.
    auto base_type_id = context.insts().Get(base_id).type_id();
    if (context.types().IsConstrainedFacetType(base_type_id)) {
      // Name lookup into a facet requires the facet type to be complete, so
      // that any names available through the facet type are known for the
      // facet.
      //
      // TODO: This should be part of AppendLookupScopesForConstant when we do
      // lookup on the facet directly instead of the facet type. For now it's
      // here to provide a better diagnostic than what we get when looking for
      // scopes directly on the facet type.
      if (!RequireCompleteType(
              context, base_type_id, SemIR::LocId(base_id), [&] {
                CARBON_DIAGNOSTIC(
                    IncompleteTypeInMemberAccessOfFacet, Error,
                    "member access into facet of incomplete type {0}",
                    SemIR::TypeId);
                return context.emitter().Build(
                    base_id, IncompleteTypeInMemberAccessOfFacet, base_type_id);
              })) {
        // If the scope is invalid in AppendLookupScopesForConstant we still
        // return true and proceed with lookup, just ignoring that scope.
        // Match behaviour here for when this moves into
        // AppendLookupScopesForConstant.
        base_type_id = SemIR::ErrorInst::TypeId;
      }

      llvm::SmallVector<LookupScope> lookup_scopes;
      if (AppendLookupScopesForConstant(
              context, loc_id, base_type_id.AsConstantId(), base_const_id,
              /*extended_scope=*/false, &lookup_scopes)) {
        // The name scope constant needs to be a type, but is currently a
        // FacetType, so perform `as type` to get a FacetAccessType.
        auto base_as_type = ExprAsType(context, loc_id, base_id);
        return LookupMemberNameInScope(context, loc_id, base_id, name_id,
                                       base_as_type.type_id.AsConstantId(),
                                       lookup_scopes,
                                       /*lookup_in_type_of_base=*/false,
                                       required, /*rewrite_target=*/false);
      }
    }
  }

  // Otherwise, handle `x.F` by performing lookup into the type of `x` (where
  // `x` is `base_id`).
  auto base_type_id = context.insts().Get(base_id).type_id();

  // Require a complete type explicitly. Materializing a temporary will too, but
  // we can produce a better diagnostic here with context about what operation
  // is being done (member access) that requires the complete type.
  //
  // TODO: ConvertToValueOrRefExpr could take a diagnoser for the operation
  // being done, to give a better error than "invalid use of" an incomplete
  // type.
  if (!RequireCompleteType(context, base_type_id, SemIR::LocId(base_id), [&] {
        CARBON_DIAGNOSTIC(IncompleteTypeInMemberAccess, Error,
                          "member access into object of incomplete type {0}",
                          TypeOfInstId);
        return context.emitter().Build(base_id, IncompleteTypeInMemberAccess,
                                       base_id);
      })) {
    return SemIR::ErrorInst::InstId;
  }

  // The base is materialized below, after lookup: a method that takes
  // `var self` is initialized by an initializing base expression itself.

  // If the type has qualifiers, use the unqualified type for lookup.
  auto unqualified_base_type_id =
      context.types().GetUnqualifiedTypeAndQualifiers(base_type_id).first;
  auto lookup_const_id =
      context.types().GetConstantId(unqualified_base_type_id);

  // TODO: If the type is a constrained facet, we look through it into the
  // facet's type (a FacetType) for names. According to the design, we shouldn't
  // need to do this, as the facet should have member names that directly name
  // members of the `impl`.
  auto base_type_as_facet = GetCanonicalFacet(
      context.sem_ir(), context.types().GetTypeInstId(base_type_id));
  auto base_type_facet_type_id =
      context.insts().Get(base_type_as_facet).type_id();
  if (context.types().IsConstrainedFacetType(base_type_facet_type_id)) {
    lookup_const_id = context.types().GetConstantId(base_type_facet_type_id);
  }

  // Perform lookup into the base type.
  llvm::SmallVector<LookupScope> lookup_scopes;
  if (AppendLookupScopesForConstant(
          context, loc_id, lookup_const_id,
          // The `self_type_const_id` should be the type of `base_id` even if
          // it's a constrained facet.
          //
          // TODO: This can be replaced with `lookup_const_id` once we stop
          // having to look through the constrained facet at its type for the
          // scope.
          base_type_id.AsConstantId(), /*extended_scope=*/false,
          &lookup_scopes)) {
    auto member_id = LookupMemberNameInScope(
        context, loc_id, base_id, name_id, lookup_const_id, lookup_scopes,
        /*lookup_in_type_of_base=*/true, required, /*rewrite_target=*/false);

    // `self` is "initialized by `x`" (see member_access.md in
    // docs/design/expressions), so a method that takes `var self` gets an
    // initializing base expression as its object, without a temporary that it
    // would copy, as a compound member access does. A call consumes the
    // initializer; any other use of the bound method materializes it
    // (`Convert`). Anything else uses a value or a reference, so materialize a
    // temporary for the base expression if necessary.
    if (!TakesVarSelf(context, member_id)) {
      base_id = ConvertToValueOrRefExpr(context, base_id);
    }

    // Perform instance binding if we found an instance member.
    member_id = PerformInstanceBinding(context, loc_id, base_id, member_id);

    return member_id;
  }

  // Materialize a temporary for the base expression if necessary.
  base_id = ConvertToValueOrRefExpr(context, base_id);
  base_type_id = context.insts().Get(base_id).type_id();

  // The base type is not a name scope. Try some fallback options.
  if (auto struct_type = context.insts().TryGetAs<SemIR::StructType>(
          context.types().GetTypeInstId(base_type_id))) {
    // TODO: Do we need to optimize this with a lookup table for O(1)?
    for (auto [i, field] : llvm::enumerate(
             context.struct_type_fields().Get(struct_type->fields_id))) {
      if (name_id == field.name_id) {
        // TODO: Model this as producing a lookup result, and do instance
        // binding separately. Perhaps a struct type should be a name scope.
        return GetOrAddInst<SemIR::StructAccess>(
            context, loc_id,
            {.type_id =
                 context.types().GetTypeIdForTypeInstId(field.type_inst_id),
             .struct_id = base_id,
             .index = SemIR::ElementIndex(i)});
      }
    }
    if (required) {
      CARBON_DIAGNOSTIC(QualifiedExprNameNotFound, Error,
                        "type {0} does not have a member `{1}`", TypeOfInstId,
                        SemIR::NameId);
      context.emitter().Emit(loc_id, QualifiedExprNameNotFound, base_id,
                             name_id);
      return SemIR::ErrorInst::InstId;
    } else {
      return SemIR::InstId::None;
    }
  }

  if (base_type_id != SemIR::ErrorInst::TypeId) {
    CARBON_DIAGNOSTIC(QualifiedExprUnsupported, Error,
                      "type {0} does not support qualified expressions",
                      TypeOfInstId);
    context.emitter().Emit(loc_id, QualifiedExprUnsupported, base_id);
  }
  return SemIR::ErrorInst::InstId;
}

// Returns the facet type that constrains the template parameter whose type the
// deferred member access's operand had in the template's definition, and sets
// `*facet_const_id` to the argument's facet value; or returns `None` if the
// operand's type was not a constrained template parameter.
static auto GetTemplateConstraintFacetType(Context& context,
                                           SemIR::InstId base_id,
                                           SemIR::ConstantId* facet_const_id)
    -> SemIR::TypeId {
  auto specific_inst = context.insts().TryGetAs<SemIR::SpecificInst>(base_id);
  if (!specific_inst) {
    return SemIR::TypeId::None;
  }
  LoadImportRef(context, specific_inst->inst_id);
  auto facet_access_type = context.types().TryGetAs<SemIR::FacetAccessType>(
      context.insts().Get(specific_inst->inst_id).type_id());
  if (!facet_access_type) {
    return SemIR::TypeId::None;
  }
  *facet_const_id = SemIR::GetConstantValueInSpecific(
      context.sem_ir(), specific_inst->specific_id,
      facet_access_type->facet_value_inst_id);
  auto facet_id = context.constant_values().GetInstIdIfValid(*facet_const_id);
  if (!facet_id.has_value()) {
    return SemIR::TypeId::None;
  }
  auto facet_type_id = context.insts().Get(facet_id).type_id();
  if (!context.types().IsConstrainedFacetType(facet_type_id)) {
    return SemIR::TypeId::None;
  }
  return facet_type_id;
}

// Looks `name_id` up in the constraint of the template parameter whose type the
// deferred member access's operand had in the template's definition: for
// `x: T` with `template T:! I`, `x.F` also finds `I.F` for the argument's facet
// (proposal 2200, "Name lookup"). Returns `None` if the operand's type was not
// such a parameter or the constraint has no such member.
static auto LookupMemberInTemplateConstraint(Context& context,
                                             SemIR::LocId loc_id,
                                             SemIR::InstId base_id,
                                             SemIR::NameId name_id)
    -> SemIR::InstId {
  auto facet_const_id = SemIR::ConstantId::None;
  auto facet_type_id =
      GetTemplateConstraintFacetType(context, base_id, &facet_const_id);
  if (!facet_type_id.has_value()) {
    return SemIR::InstId::None;
  }
  auto facet_type_const_id = context.types().GetConstantId(facet_type_id);
  llvm::SmallVector<LookupScope> lookup_scopes;
  if (!AppendLookupScopesForConstant(context, loc_id, facet_type_const_id,
                                     facet_const_id, /*extended_scope=*/false,
                                     &lookup_scopes)) {
    return SemIR::InstId::None;
  }
  // Probe first, so that a name the constraint lacks is not diagnosed.
  if (!LookupQualifiedName(context, loc_id, name_id, lookup_scopes,
                           /*required=*/false)
           .scope_result.is_found()) {
    return SemIR::InstId::None;
  }
  // An associated entity found in the constraint is accessed in the
  // argument's type through its impl, as `x.(I.F)` is.
  auto member_id = LookupMemberNameInScope(
      context, loc_id, base_id, name_id, facet_type_const_id, lookup_scopes,
      /*lookup_in_type_of_base=*/true, /*required=*/true,
      /*rewrite_target=*/false);
  if (member_id == SemIR::ErrorInst::InstId) {
    return member_id;
  }
  // A member requirement of a `template constraint` is satisfied by the type's
  // own member of that name (structural conformance), so it names the same
  // entity as the lookup in the type, which decides.
  if (GetStructuralRequirementOfType(context,
                                     context.insts().Get(member_id).type_id())
          .has_value()) {
    return SemIR::InstId::None;
  }
  return PerformInstanceBinding(context, loc_id, base_id, member_id);
}

// Returns whether two member access results name the same entity: the
// function a bound method binds, or the result itself.
static auto SameMemberEntity(Context& context, SemIR::InstId a_id,
                             SemIR::InstId b_id) -> bool {
  auto a = SemIR::GetCallee(context.sem_ir(), a_id);
  auto b = SemIR::GetCallee(context.sem_ir(), b_id);
  auto* a_fn = std::get_if<SemIR::CalleeFunction>(&a);
  auto* b_fn = std::get_if<SemIR::CalleeFunction>(&b);
  if (a_fn && b_fn) {
    return a_fn->function_id == b_fn->function_id &&
           a_fn->enclosing_specific_id == b_fn->enclosing_specific_id;
  }
  if (a_fn || b_fn) {
    // A function and a member that is not a function: a field, or a
    // constant of another kind.
    return false;
  }
  // Two members that are not functions name the same entity only if they
  // have the same constant value; a member without one (a field) is distinct
  // from every other result.
  auto a_const_id = context.constant_values().Get(a_id);
  return a_const_id.is_constant() &&
         a_const_id == context.constant_values().Get(b_id);
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::AccessMemberAction action) -> SemIR::InstId {
  // Proposal 2200: a member of a template-dependent operand is looked up in
  // the argument's type and in the template parameter's constraint; if both
  // find it, they must find the same entity.
  auto constraint_member_id = LookupMemberInTemplateConstraint(
      context, loc_id, action.base_id, action.name_id);
  if (!constraint_member_id.has_value()) {
    return PerformActionHelper(context, loc_id, action.base_id, action.name_id,
                               /*required=*/true);
  }
  auto type_member_id = PerformActionHelper(context, loc_id, action.base_id,
                                            action.name_id, /*required=*/false);
  if (!type_member_id.has_value() ||
      type_member_id == SemIR::ErrorInst::InstId) {
    return constraint_member_id;
  }
  if (constraint_member_id != SemIR::ErrorInst::InstId &&
      !SameMemberEntity(context, type_member_id, constraint_member_id)) {
    CARBON_DIAGNOSTIC(TemplateMemberLookupAmbiguous, Error,
                      "member name `{0}` names different entities in type {1} "
                      "and in its constraint {2}",
                      SemIR::NameId, SemIR::TypeId, SemIR::TypeId);
    // The argument's type, and the constraint's facet type: the type of the
    // facet value that `LookupMemberInTemplateConstraint` found.
    auto base_type_id = context.insts().Get(action.base_id).type_id();
    auto facet_const_id = SemIR::ConstantId::None;
    auto facet_type_id = GetTemplateConstraintFacetType(context, action.base_id,
                                                        &facet_const_id);
    context.emitter().Emit(loc_id, TemplateMemberLookupAmbiguous,
                           action.name_id, base_type_id, facet_type_id);
    return SemIR::ErrorInst::InstId;
  }
  return type_member_id;
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::AccessOptionalMemberAction action) -> SemIR::InstId {
  return PerformActionHelper(context, loc_id, action.base_id, action.name_id,
                             /*required=*/false);
}

// Logic shared by GetAssociatedValue() and PerformCompoundMemberAccess().
static auto GetAssociatedValueImpl(Context& context, SemIR::LocId loc_id,
                                   SemIR::InstId base_id,
                                   const SemIR::AssociatedEntity& assoc_entity,
                                   SemIR::SpecificInterface specific_interface)
    -> SemIR::InstId {
  // Convert to the interface type of the associated member, to get a facet
  // value.
  auto interface_type_id = GetInterfaceType(
      context, specific_interface.interface_id, specific_interface.specific_id);
  auto self_facet_inst_id =
      ConvertToValueOfType(context, loc_id, base_id, interface_type_id);
  if (self_facet_inst_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  auto self_facet_const_id = context.constant_values().Get(self_facet_inst_id);

  // TODO: We should be able to lookup constant associated values from runtime
  // facet values by using their FacetType only, but we assume constant values
  // for impl lookup at the moment.
  if (!self_facet_const_id.is_constant()) {
    context.TODO(loc_id, "associated value lookup on runtime facet value");
    return SemIR::ErrorInst::InstId;
  }

  // TODO: If `ConvertToValueOfType` returned a `FacetValue`, we already got a
  // witness for this interface there. We don't need to do both a
  // ConvertToValueOfType and LookupImplWitness, that is redundant. Since we
  // want to do LookupImplWitness unconditionally (eg. if `base_id` has exactly
  // the right FacetType already), can we drop the ConvertToValueOfType step?
  auto lookup_result = LookupImplWitness(
      context, loc_id, self_facet_const_id,
      EvalOrAddInst(
          context, loc_id,
          FacetTypeFromInterface(context, specific_interface.interface_id,
                                 specific_interface.specific_id)));
  CARBON_CHECK(lookup_result.has_value());
  auto witness_id =
      GetWitnessFromSingleImplLookupResult(context, lookup_result);

  const auto& interface =
      context.interfaces().Get(specific_interface.interface_id);

  auto interface_with_self_specific_id = MakeSpecificWithInnerSelf(
      context, loc_id, interface.generic_id, interface.generic_with_self_id,
      specific_interface.specific_id, self_facet_const_id);

  // Before we can access the element of the witness, we need to figure out
  // the type of that element. It depends on the self type and the specific
  // interface.
  auto assoc_type_id = GetTypeForSpecificAssociatedEntity(
      context, interface_with_self_specific_id, assoc_entity.decl_id);
  // Now that we have the witness, an index into it, and the type of the
  // result, return the element of the witness.
  return GetOrAddInst<SemIR::ImplWitnessAccess>(context, loc_id,
                                                {.type_id = assoc_type_id,
                                                 .witness_id = witness_id,
                                                 .index = assoc_entity.index});
}

auto GetAssociatedValue(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId base_id,
                        SemIR::ConstantId assoc_entity_const_id,
                        SemIR::SpecificInterface specific_interface)
    -> SemIR::InstId {
  // TODO: This function shares a code with PerformCompoundMemberAccess(),
  // it would be nice to reduce the duplication.

  auto assoc_entity =
      context.constant_values().GetInstAs<SemIR::AssociatedEntity>(
          assoc_entity_const_id);
  auto decl_id = assoc_entity.decl_id;
  LoadImportRef(context, decl_id);

  return GetAssociatedValueImpl(context, loc_id, base_id, assoc_entity,
                                specific_interface);
}

// If `member_id` names a requirement `fn` of a `template constraint`, converts
// the requirement's self type (the base's type for a method, the base itself
// for an associated function) to the constraint's facet type (the structural
// check) and returns that type's own member of the requirement's name, to be
// instance-bound by the caller.
// Returns `ErrorInst` if the conversion or the lookup failed (diagnosed when
// `diagnose`; silent otherwise), and `None` if `member_id` is not such a
// requirement.
static auto RedirectStructuralRequirementAccess(
    Context& context, SemIR::LocId loc_id, SemIR::InstId base_id,
    SemIR::InstId member_id, bool diagnose) -> SemIR::InstId {
  auto requirement = GetStructuralRequirementRef(context, member_id);
  if (!requirement) {
    return SemIR::InstId::None;
  }
  const auto& function = *requirement->function;
  const auto& constraint =
      context.named_constraints().Get(requirement->named_constraint_id);

  // The facet type to convert to is the constraint-without-self specific: the
  // one a `StructuralRequirementType` carries, or else the requirement's
  // enclosing constraint-with-self specific (the constraint's arguments
  // followed by `Self`) with `Self` dropped.
  auto without_self_specific_id = requirement->without_self_specific_id;
  if (constraint.generic_id.has_value() &&
      !without_self_specific_id.has_value()) {
    if (!requirement->with_self_specific_id.has_value()) {
      if (diagnose) {
        context.TODO(loc_id,
                     "compound member access through a generic `template "
                     "constraint` requirement");
      }
      return SemIR::ErrorInst::InstId;
    }
    auto with_self_args = context.inst_blocks().Get(
        context.specifics().Get(requirement->with_self_specific_id).args_id);
    without_self_specific_id = MakeSpecific(
        context, loc_id, constraint.generic_id, with_self_args.drop_back());
  }
  auto facet_type_id = GetNamedConstraintType(
      context, requirement->named_constraint_id, without_self_specific_id);

  // The requirement's self type must satisfy the constraint: convert it to the
  // constraint's facet type. When `diagnose`, the conversion diagnoses an
  // unsatisfied requirement with its structural notes. For a method, the self
  // type is the type of the base (`x.(HasGet.Get)` with `x: C`), as Step 2a
  // performs impl lookup in the base's type; for an associated function it is
  // the base itself, a type or a facet (`C.(HasMake.Make)`, or `T` in
  // `T.(HasMake.Make)` once a template's `T` is concrete), as Step 2b converts
  // the base itself (`GetAssociatedValueImpl`).
  auto lookup_const_id = SemIR::ConstantId::None;
  auto self_type_const_id = SemIR::ConstantId::None;
  bool is_method = function.self_param_id.has_value();
  if (is_method) {
    auto base_type_id = context.insts().Get(base_id).type_id();
    auto unqualified_base_type_id =
        context.types().GetUnqualifiedTypeAndQualifiers(base_type_id).first;
    if (ConvertToValueOfType(
            context, loc_id,
            context.types().GetTypeInstId(unqualified_base_type_id),
            facet_type_id, diagnose) == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    lookup_const_id = context.types().GetConstantId(unqualified_base_type_id);
    self_type_const_id = base_type_id.AsConstantId();
  } else {
    auto self_facet_id =
        ConvertToValueOfType(context, loc_id, base_id, facet_type_id, diagnose);
    if (self_facet_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    // A satisfied conversion of a concrete base to a concrete facet type gives
    // a concrete facet. A runtime facet value is not constant, as upstream's
    // associated value lookup also leaves open. A facet type that depends on a
    // symbolic constant gives a symbolic facet even for a concrete base: a
    // constraint argument naming a checked generic's parameter
    // (`C.(Has(T).N)`), or the enclosing `Self` of a constraint declared in
    // another constraint's or an interface's body (`C.(Outer.Inner.N)`).
    // Neither is redirected here; a method's redirect looks into the base's
    // type instead.
    auto self_facet_const_id = context.constant_values().Get(self_facet_id);
    if (!self_facet_const_id.is_concrete()) {
      if (diagnose) {
        if (self_facet_const_id.is_constant()) {
          context.TODO(loc_id,
                       "compound member access to a `template constraint` "
                       "requirement through a symbolic facet");
        } else {
          context.TODO(loc_id,
                       "compound member access to a `template constraint` "
                       "requirement through a runtime facet value");
        }
      }
      return SemIR::ErrorInst::InstId;
    }
    lookup_const_id =
        GetCanonicalQuerySelfForLookupImplWitness(context, self_facet_const_id);
    if (lookup_const_id == SemIR::ErrorInst::ConstantId) {
      return SemIR::ErrorInst::InstId;
    }
    self_type_const_id = lookup_const_id;
  }

  // The structural witness is the type's own member set: look the requirement's
  // name up in the self type's scopes, as `x.Get` or `C.Make` would, with the
  // access context of that scope.
  llvm::SmallVector<LookupScope> lookup_scopes;
  if (!AppendLookupScopesForConstant(
          context, loc_id, lookup_const_id, self_type_const_id,
          /*extended_scope=*/false, &lookup_scopes)) {
    // The conversion succeeded, so the type was a name scope with the member.
    CARBON_FATAL("Structurally satisfying type {0} is not a name scope",
                 context.constant_values().GetInstId(lookup_const_id));
  }
  AccessInfo access_info = {
      .constant_id = lookup_const_id,
      .highest_allowed_access =
          GetHighestAllowedAccess(context, lookup_const_id),
  };
  MemberLookupInfo info;
  auto redirected_id = LookupMemberNameInTypeScopes(
      context, loc_id, base_id, function.name_id, lookup_const_id,
      lookup_scopes, /*lookup_in_type_of_base=*/is_method,
      /*required=*/diagnose, access_info, diagnose, &info);
  if (!info.found) {
    return SemIR::ErrorInst::InstId;
  }
  return redirected_id;
}

static auto PerformCompoundMemberAccessAction(
    Context& context, SemIR::LocId loc_id, SemIR::InstId base_id,
    SemIR::InstId member_expr_id, bool diagnose = true,
    Diagnoser missing_impl_diagnostic = nullptr) -> SemIR::InstId {
  auto base_type_id = context.insts().Get(base_id).type_id();
  auto base_type_const_id = context.types().GetConstantId(base_type_id);

  auto member_id = member_expr_id;
  auto member = context.insts().Get(member_id);

  // If the member expression names an associated entity, impl lookup is always
  // performed using the type of the base expression.
  if (auto assoc_type = context.types().TryGetAs<SemIR::AssociatedEntityType>(
          member.type_id())) {
    // Step 1: figure out the type of the associated entity from the interface.

    auto value_inst_id = context.constant_values().GetConstantInstId(member_id);
    // TODO: According to
    // https://docs.carbon-lang.dev/docs/design/expressions/member_access.html#member-resolution
    // > For a compound member access, the second operand is evaluated as a
    // > compile-time constant to determine the member being accessed. The
    // > evaluation is required to succeed [...]
    if (!value_inst_id.has_value()) {
      context.TODO(loc_id, "Non-constant associated entity value");
      return SemIR::ErrorInst::InstId;
    }
    auto assoc_entity =
        context.insts().GetAs<SemIR::AssociatedEntity>(value_inst_id);
    auto decl_id = assoc_entity.decl_id;
    LoadImportRef(context, decl_id);
    auto decl_value_id = context.constant_values().GetConstantInstId(decl_id);
    auto decl_type_id = context.insts().Get(decl_value_id).type_id();

    if (IsInstanceType(context, decl_type_id)) {
      // Step 2a: For instance methods, lookup the impl of the interface for
      // this type and get the method.
      member_id = PerformInstanceImplAccess(context, loc_id, base_type_const_id,
                                            assoc_type->GetSpecificInterface(),
                                            member_id, diagnose,
                                            missing_impl_diagnostic);
      // Next we will perform instance binding.
    } else {
      // Step 2b: For non-instance methods and associated constants, we access
      // the value of the associated constant, and don't do any instance
      // binding.
      return GetAssociatedValueImpl(context, loc_id, base_id, assoc_entity,
                                    assoc_type->GetSpecificInterface());
    }
  }

  // A member that is a requirement of a `template constraint`
  // (`x.(HasGet.Get)`) is redirected to the base type's OWN member of that
  // name, after converting the base type to the constraint's facet type (the
  // structural check, with its diagnostics). There is no witness table; the
  // type's member set is the witness.
  if (auto redirected_id = RedirectStructuralRequirementAccess(
          context, loc_id, base_id, member_id, diagnose);
      redirected_id.has_value()) {
    member_id = redirected_id;
    if (member_id == SemIR::ErrorInst::InstId) {
      return member_id;
    }
  }

  // Perform instance binding if we found an instance member.
  member_id = PerformInstanceBinding(context, loc_id, base_id, member_id);

  // If we didn't perform impl lookup or instance binding, that's an error
  // because the base expression is not used for anything.
  if (member_id == member_expr_id &&
      member.type_id() != SemIR::ErrorInst::TypeId) {
    // As a special case, an integer-valued expression can be used as a member
    // name when indexing a tuple.
    if (context.constant_values().InstIs<SemIR::TupleType>(
            base_type_const_id)) {
      return PerformTupleAccess(context, loc_id, base_id, member_expr_id);
    }

    CARBON_DIAGNOSTIC(CompoundMemberAccessDoesNotUseBase, Error,
                      "member name of type {0} in compound member access is "
                      "not an instance member or an interface member",
                      TypeOfInstId);
    context.emitter().Emit(loc_id, CompoundMemberAccessDoesNotUseBase,
                           member_id);
  }

  return member_id;
}

auto PerformCompoundMemberAccess(Context& context, SemIR::LocId loc_id,
                                 SemIR::InstId base_id,
                                 SemIR::InstId member_expr_id, bool diagnose,
                                 Diagnoser missing_impl_diagnostic)
    -> SemIR::InstId {
  if (auto splice_inst_id = AddActionSpliceIfDependent(
          context, loc_id, SemIR::TypeInstId::None,
          SemIR::CompoundMemberAccessAction{.type_id = SemIR::InstType::TypeId,
                                            .base_id = base_id,
                                            .member_expr_id = member_expr_id});
      splice_inst_id.has_value()) {
    // TODO: CHECK-fail if diagnose is false. The caller shouldn't be asking us
    // to check whether a template-dependent compound member access is valid.
    return splice_inst_id;
  }
  return PerformCompoundMemberAccessAction(context, loc_id, base_id,
                                           member_expr_id, diagnose,
                                           missing_impl_diagnostic);
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::CompoundMemberAccessAction action) -> SemIR::InstId {
  return PerformCompoundMemberAccessAction(context, loc_id, action.base_id,
                                           action.member_expr_id);
}

auto PerformTupleAccess(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId tuple_inst_id,
                        SemIR::InstId index_inst_id) -> SemIR::InstId {
  // Proposal 2200: tuple element access into a template-dependent operand
  // whose type's kind is not known yet is checked on instantiation.
  if (IsOpaqueTemplateDependentType(
          context, context.insts().Get(tuple_inst_id).type_id())) {
    return AddDependentActionSplice<SemIR::TupleIndexAction>(
        context, loc_id,
        {.type_id = SemIR::InstType::TypeId,
         .tuple_id = tuple_inst_id,
         .index_id = index_inst_id},
        SemIR::TypeInstId::None);
  }
  tuple_inst_id = ConvertToValueOrRefExpr(context, tuple_inst_id);
  // A base whose conversion failed has been diagnosed, as when `Convert`
  // refuses a value that holds a `template constraint` requirement
  // (`(HasN.N, 1).1`).
  if (tuple_inst_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  auto tuple_type_id = context.insts().Get(tuple_inst_id).type_id();

  auto tuple_type = context.types().TryGetAs<SemIR::TupleType>(tuple_type_id);
  if (!tuple_type) {
    CARBON_DIAGNOSTIC(TupleIndexOnANonTupleType, Error,
                      "type {0} does not support tuple indexing; only "
                      "tuples can be indexed that way",
                      TypeOfInstId);
    context.emitter().Emit(loc_id, TupleIndexOnANonTupleType, tuple_inst_id);
    return SemIR::ErrorInst::InstId;
  }

  auto diag_non_constant_index = [&] {
    // TODO: Decide what to do if the index is a symbolic constant.
    CARBON_DIAGNOSTIC(TupleIndexNotConstant, Error,
                      "tuple index must be a constant");
    context.emitter()
        .Build(loc_id, TupleIndexNotConstant)
        .ExtraRange(index_inst_id)
        .Emit();
    return SemIR::ErrorInst::InstId;
  };
  // Diagnose a non-constant index prior to conversion to IntLiteral, because
  // the conversion will fail if the index is not constant.
  if (!context.constant_values().Get(index_inst_id).is_concrete()) {
    return diag_non_constant_index();
  }

  SemIR::TypeId element_type_id = SemIR::ErrorInst::TypeId;
  index_inst_id = ConvertToValueOfType(
      context, SemIR::LocId(index_inst_id), index_inst_id,
      GetSingletonType(context, SemIR::IntLiteralType::TypeInstId));
  auto index_const_id = context.constant_values().Get(index_inst_id);
  if (index_const_id == SemIR::ErrorInst::ConstantId) {
    return SemIR::ErrorInst::InstId;
  } else if (!index_const_id.is_concrete()) {
    return diag_non_constant_index();
  }

  auto index_literal =
      context.constant_values().GetInstAs<SemIR::IntValue>(index_const_id);
  auto type_block = context.inst_blocks().Get(tuple_type->type_elements_id);
  // A pack segment whose arity only a specific knows, such as the one element
  // of `(... each T)`, has no fixed position for the elements at and after it;
  // indexing them needs the design's "Pack expansion splitting" and "Tuple
  // indexing" reductions for an integer index (docs/design/variadics.md,
  // "Reduction rules").
  const auto* segment = llvm::find_if(type_block, [&](SemIR::InstId id) {
    return context.insts().Is<SemIR::PackType>(id);
  });
  auto segment_index = static_cast<uint64_t>(segment - type_block.begin());
  if (segment != type_block.end() &&
      context.ints().Get(index_literal.int_id).uge(segment_index)) {
    context.TODO(loc_id, "tuple index at or after a pack segment");
    return SemIR::ErrorInst::InstId;
  }
  std::optional<llvm::APInt> index_val = ValidateTupleIndex(
      context, loc_id, tuple_inst_id, index_literal, type_block.size());
  if (!index_val) {
    return SemIR::ErrorInst::InstId;
  }

  // TODO: Handle the case when `index_val->getZExtValue()` has too many bits.
  element_type_id = context.types().GetTypeIdForTypeInstId(
      type_block[index_val->getZExtValue()]);
  auto tuple_index = SemIR::ElementIndex(index_val->getZExtValue());

  return GetOrAddInst<SemIR::TupleAccess>(context, loc_id,
                                          {.type_id = element_type_id,
                                           .tuple_id = tuple_inst_id,
                                           .index = tuple_index});
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::TupleIndexAction action) -> SemIR::InstId {
  return PerformTupleAccess(context, loc_id, action.tuple_id, action.index_id);
}

}  // namespace Carbon::Check
