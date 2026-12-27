// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/custom_witness.h"

#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Decl.h"
#include "llvm/ADT/APFloat.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/Support/SaveAndRestore.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/call.h"
#include "toolchain/check/class.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/function.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/return.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/sem_ir/associated_constant.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/constant.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Make the CanonicalKey for a generated function `op_name_id` in the interface
// `core_specific_interface`.
static auto MakeGeneratedFunctionKey(
    Context& context, SemIR::SpecificInterface core_specific_interface,
    SemIR::TypeId self_type_id, SemIR::NameId op_name_id)
    -> SemIR::GeneratedFunction::CanonicalKey {
  // TODO: We'd like to build an Interface-with-Self specific here for the key,
  // via MakeSpecificWithInnerSelf. But we are unable to make a facet value for
  // Self with GetConstantFacetValueForTypeAndInterface() as we have no witness
  // for the interface, because we don't have a CustomWitness instruction yet.
  // To do so, we need to move the witness table out of the CustomWitness
  // instruction, so that we can reorder things. Then we can make the
  // CustomWitness inst first, and mutate the table as we build up the entries
  // for it. For now, we use the InterfaceId and Interface-without-Self
  // specific, and store the self TypeId separately instead.
  auto specific_interface_id =
      context.specific_interfaces().Add(core_specific_interface);

  return SemIR::GeneratedFunction::CanonicalKey{specific_interface_id,
                                                self_type_id, op_name_id};
}
// Attempts to return the canonical Function for a generated function.
//
// On success, returns the Decl and Function IDs of the canonical Function.
// Otherwise, it returns None for those IDs.
static auto TryGetGeneratedFunction(Context& context,
                                    SemIR::GeneratedFunction::CanonicalKey key)
    -> std::pair<SemIR::InstId, SemIR::FunctionId> {
  if (auto generated_id = context.generated_functions().Lookup(key);
      generated_id.has_value()) {
    const auto& generated = context.generated_functions().Get(generated_id);
    return {generated.decl_id, generated.function_id};
  }
  return {SemIR::InstId::None, SemIR::FunctionId::None};
}

static auto MakeCoreSpecificInterface(
    Context& context, SemIR::LocId loc_id, SemIR::InterfaceId interface_id,
    SemIR::GenericId interface_generic_id,
    llvm::ArrayRef<SemIR::TypeId> param_types_without_self)
    -> SemIR::SpecificInterface {
  llvm::SmallVector<SemIR::InstId> params_without_self(
      llvm::map_range(param_types_without_self, [&](SemIR::TypeId type_id) {
        return context.types().GetTypeInstId(type_id);
      }));
  CARBON_CHECK(!params_without_self.empty() ==
               interface_generic_id.has_value());
  auto specific_id = SemIR::SpecificId::None;
  if (!params_without_self.empty()) {
    specific_id = MakeSpecific(context, loc_id, interface_generic_id,
                               params_without_self);
  }
  return {interface_id, specific_id};
}

// Returns a manufactured operator function.
auto MakeBuiltinOperatorFunction(Context& context, SemIR::LocId loc_id,
                                 llvm::ArrayRef<SemIR::TypeId> param_types,
                                 SemIR::TypeId return_type_id,
                                 CoreIdentifier op_name,
                                 SemIR::BuiltinFunctionKind builtin_kind,
                                 SemIR::InterfaceId interface_id)
    -> SemIR::InstId {
  CARBON_CHECK(!param_types.empty());
  auto self_type_id = param_types.consume_front();
  auto name_id = context.core_identifiers().AddNameId(op_name);
  const auto& interface = context.interfaces().Get(interface_id);
  auto specific_interface = MakeCoreSpecificInterface(
      context, loc_id, interface_id, interface.generic_id, param_types);
  auto canonical_key = MakeGeneratedFunctionKey(context, specific_interface,
                                                self_type_id, name_id);
  auto [decl_id, function_id] = TryGetGeneratedFunction(context, canonical_key);
  if (!decl_id.has_value()) {
    llvm::SmallVector<ParamPatternKind> param_kinds(param_types.size(),
                                                    ParamPatternKind::Value);
    std::tie(decl_id, function_id) = MakeGeneratedFunctionDecl(
        context, SemIR::LocId::None,
        {.parent_scope_id = interface.scope_with_self_id,
         .name_id = name_id,
         .self_type_id = self_type_id,
         .self_kind = ParamPatternKind::Value,
         .param_type_ids = param_types,
         .param_kinds = param_kinds,
         .return_form = return_type_id == SemIR::TypeId::None
                            ? Context::FormExpr::None
                            : ReturnExprAsForm(context, SemIR::LocId::None,
                                               context.types().GetTypeInstId(
                                                   return_type_id))});
    auto& function = context.functions().Get(function_id);
    function.SetGenerated(context.generated_functions().Add(
        {.canonical_key = canonical_key,
         .function_id = function_id,
         .decl_id = decl_id,
         .builtin_function_kind = builtin_kind}));
  }

  return decl_id;
}

// Returns a FacetType that contains only the query interface.
static auto GetFacetTypeForQuerySpecificInterface(
    Context& context, SemIR::LocId loc_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::ConstantId {
  // The Self facet will have type FacetType, for the query interface.
  auto const_id = EvalOrAddInst<SemIR::FacetType>(
      context, loc_id,
      FacetTypeFromInterface(context, query_specific_interface.interface_id,
                             query_specific_interface.specific_id));
  return const_id;
}

// The format for `Destroy.Op`.
enum class DestroyFormat {
  NoDestroy,
  Trivial,
  NonTrivial,
};

namespace {
// RAII wrapper around a block for lookup-related instructions, so that we can
// look up destruction interfaces to determine a type's destroy format.
// The block is popped and discarded when the wrapper is destroyed.
//
// Automatically looks up `Core.SubobjectDestroy` and `Core.Destroy` upon
// construction, since they're always required. Looking up `Core.TrivialDestroy`
// is deferred until necessary.
class DestroyFormatWitnessContext {
 public:
  DestroyFormatWitnessContext(DestroyFormatWitnessContext&& other)
      : context_(std::exchange(other.context_, nullptr)),
        subobject_destroy_interface_(
            std::exchange(other.subobject_destroy_interface_,
                          SemIR::SpecificInterface::None)),
        destroy_interface_(std::exchange(other.destroy_interface_,
                                         SemIR::SpecificInterface::None)) {}

  DestroyFormatWitnessContext(const DestroyFormatWitnessContext&) = delete;
  auto operator=(DestroyFormatWitnessContext&&) -> void = delete;
  auto operator=(const DestroyFormatWitnessContext&) -> void = delete;

  // Starts the block and returns a context wrapper if the facets for
  // `SubobjectDestroy` and `Destroy` can be found.
  //
  // Returns `std::nullopt` if `SubobjectDestroy` or `Destroy` can't be found.
  static auto PrepareForLookup(Context& context, SemIR::LocId loc_id)
      -> std::optional<DestroyFormatWitnessContext> {
    auto subobject_destroy_interface_id =
        GetCoreInterfaceId(context, loc_id, CoreIdentifier::SubobjectDestroy);
    if (!subobject_destroy_interface_id.has_value()) {
      return std::nullopt;
    }

    auto destroy_interface_id =
        GetCoreInterfaceId(context, loc_id, CoreIdentifier::DestroyImpl);
    if (!destroy_interface_id.has_value()) {
      return std::nullopt;
    }

    return DestroyFormatWitnessContext(context, subobject_destroy_interface_id,
                                       destroy_interface_id);
  }

  // Cleans up the block that was created during construction.
  ~DestroyFormatWitnessContext() {
    if (context_) {
      DiscardGenericDecl(*context_);
      context_->inst_block_stack().PopAndDiscard();
    }
  }

  // Determines the destroy format for `type_inst_id`.
  //
  // Returns:
  //   -   `std::nullopt`, if a toolchain error occurs (e.g. failed to look up
  //       `Core.SubobjectDestroy`, `Core.Destroy`, or `Core.Destroy.Op`);
  //   -   `DestroyFormat::NoDestroy`, if `Core.SubobjectDestroy.Op` doesn't
  //       exist;
  //   -   `DestroyFormat::Trivial`, if `Core.SubobjectDestroy.Op` and
  //       `Core.Destroy.Op` are both no-ops;
  //   -   `DestroyFormat::NonTrivial`, otherwise;
  auto GetDestroyFormatForOneType(Context& context, SemIR::LocId loc_id,
                                  SemIR::TypeInstId type_inst_id)
      -> std::optional<DestroyFormat> {
    const auto op_name_id =
        context.core_identifiers().AddNameId(CoreIdentifier::Op);

    auto subobject_destroy_op_fn_id =
        GetAssociatedFunction(context, loc_id, type_inst_id,
                              subobject_destroy_interface_, op_name_id);
    if (subobject_destroy_op_fn_id == std::nullopt) {
      return std::nullopt;
    }

    // `SubobjectDestroy.Op`'s definition is provided by the toolchain. Being
    // unable to find `SubobjectDestroy.Op` signals that the object can't be
    // destroyed.
    if (*subobject_destroy_op_fn_id == SemIR::FunctionId::None) {
      return DestroyFormat::NoDestroy;
    }

    const auto& subobject_destroy_op_fn =
        context.functions().Get(*subobject_destroy_op_fn_id);
    if (auto builtin_kind =
            subobject_destroy_op_fn.GetBuiltinFunctionKind(context.sem_ir());
        builtin_kind == SemIR::BuiltinFunctionKind::None) {
      return DestroyFormat::NonTrivial;
    }

    auto destroy_op_fn_id = GetAssociatedFunction(
        context, loc_id, type_inst_id, destroy_interface_, op_name_id);
    if (destroy_op_fn_id == std::nullopt) {
      // The toolchain diagnoses a missing `Core.Destroy` elsewhere.
      return std::nullopt;
    }

    if (*destroy_op_fn_id == SemIR::FunctionId::None) {
      CARBON_DIAGNOSTIC(MissingImplForCoreDestroyOp, Error,
                        "`{}` declares a custom implementation for "
                        "`Core.Destroy`, but doesn't define `Core.Destroy.Op`",
                        SemIR::TypeInstId);
      context.emitter().Emit(loc_id, MissingImplForCoreDestroyOp, type_inst_id);
      return std::nullopt;
    }
    const auto& destroy_op_fn = context.functions().Get(*destroy_op_fn_id);
    auto builtin_kind = destroy_op_fn.GetBuiltinFunctionKind(context.sem_ir());
    return builtin_kind == SemIR::BuiltinFunctionKind::NoOp
               ? DestroyFormat::Trivial
               : DestroyFormat::NonTrivial;
  }

 private:
  Context* context_;
  SemIR::SpecificInterface subobject_destroy_interface_;
  SemIR::SpecificInterface destroy_interface_;

  // Private non-static data members prevent us from treating this type as an
  // aggregate.
  DestroyFormatWitnessContext(Context& context,
                              SemIR::InterfaceId subobject_destroy_interface_id,
                              SemIR::InterfaceId destroy_interface_id)
      : context_(&context),
        subobject_destroy_interface_{
            .interface_id = subobject_destroy_interface_id,
            .specific_id = SemIR::SpecificId::None},
        destroy_interface_{.interface_id = destroy_interface_id,
                           .specific_id = SemIR::SpecificId::None} {
    context.inst_block_stack().Push();
    StartGenericDecl(context);
  }
};
}  // namespace

// Determines the destroy format for an array type.
//
// Returns:
//   -   `DestroyFormat::Trivial` for empty arrays;
//   -   The array's element type for non-empty arrays;
//   -   `std::nullopt`, if a toolchain error occurs (e.g. failed to look up
//       `Core.SubobjectDestroy`);
static auto GetArrayDestroyFormat(Context& context, SemIR::LocId loc_id,
                                  SemIR::ArrayType array_type,
                                  DestroyFormatWitnessContext& witness_context)
    -> std::optional<DestroyFormat> {
  // A zero element array is always trivially destructible.
  if (auto int_bound = context.sem_ir().GetZExtIntValue(array_type.bound_id);
      !int_bound || *int_bound == 0) {
    return DestroyFormat::Trivial;
  }

  // Verify the element can be destroyed.
  return witness_context.GetDestroyFormatForOneType(
      context, loc_id, array_type.element_type_inst_id);
}

// Determines the destroy format for a struct type.
//
// Returns:
//   -   `std::nullopt`, if a toolchain error occurs (e.g. failed to look up
//       `Core.SubobjectDestroy`);
//   -   Otherwise, `DestroyFormat::NoDestroy`, if any subobject's destroy
//       format is `DestroyFormat::NoDestroy`;
//   -   Otherwise, `DestroyFormat::NonTrivial`, if any subobject's destroy
//       format is `DestroyFormat::NonTrivial`;
//   -   Otherwise, `DestroyFormat::Trivial`.
static auto GetStructDestroyFormat(
    Context& context, SemIR::LocId loc_id,
    llvm::ArrayRef<SemIR::StructTypeField> fields,
    DestroyFormatWitnessContext& witness_context)
    -> std::optional<DestroyFormat> {
  auto result = DestroyFormat::Trivial;
  for (const auto& subobject : fields) {
    auto destroy_format = witness_context.GetDestroyFormatForOneType(
        context, loc_id, subobject.type_inst_id);
    if (!destroy_format) {
      return std::nullopt;
    }

    if (*destroy_format == DestroyFormat::NoDestroy) {
      return DestroyFormat::NoDestroy;
    }

    result = std::max(result, *destroy_format);
  }

  return result;
}

// Determines the destroy format for a tuple type.
//
// Returns:
//   -   `std::nullopt`, if a toolchain error occurs (e.g. failed to look up
//       `Core.SubobjectDestroy`);
//   -   Otherwise, `DestroyFormat::NoDestroy`, if any subobject's destroy
//       format is `DestroyFormat::NoDestroy`;
//   -   Otherwise, `DestroyFormat::NonTrivial`, if any subobject's destroy
//       format is `DestroyFormat::NonTrivial`;
//   -   Otherwise, `DestroyFormat::Trivial`.
static auto GetTupleDestroyFormat(Context& context, SemIR::LocId loc_id,
                                  SemIR::TypeInstId type_id,
                                  DestroyFormatWitnessContext& witness_context)
    -> std::optional<DestroyFormat> {
  auto tuple_type = context.insts().GetAs<SemIR::TupleType>(type_id);
  auto block = context.inst_blocks().Get(tuple_type.type_elements_id);
  if (block.empty()) {
    return DestroyFormat::Trivial;
  }

  auto result = DestroyFormat::Trivial;
  for (const auto& element_id : block) {
    auto destroy_format = witness_context.GetDestroyFormatForOneType(
        context, loc_id, context.types().GetAsTypeInstId(element_id));
    if (!destroy_format) {
      return std::nullopt;
    }

    if (*destroy_format == DestroyFormat::NoDestroy) {
      return DestroyFormat::NoDestroy;
    }

    result = std::max(result, *destroy_format);
  }

  return result;
}

static auto HasUserDestroyImpl(Context& context, SemIR::ClassType class_type,
                               const SemIR::Class& class_info,
                               bool outside_core_only) -> bool;

// Returns the type of the base of `class_info` in `specific_id` if that base is
// an abstract Carbon class, and `None` otherwise. A C++ base is destroyed by
// C++ (`LookupCppImpl`), abstract or not.
static auto GetAbstractBaseType(Context& context,
                                const SemIR::Class& class_info,
                                SemIR::SpecificId specific_id)
    -> SemIR::TypeId {
  auto base_type_id = class_info.GetBaseType(context.sem_ir(), specific_id);
  if (!base_type_id.has_value()) {
    return SemIR::TypeId::None;
  }
  auto base_class_type =
      context.types().TryGetAs<SemIR::ClassType>(base_type_id);
  if (!base_class_type) {
    return SemIR::TypeId::None;
  }
  const auto& base_class_info =
      context.classes().Get(base_class_type->class_id);
  if (base_class_info.inheritance_kind !=
          SemIR::Class::InheritanceKind::Abstract ||
      context.name_scopes().Get(base_class_info.scope_id).is_cpp_scope()) {
    return SemIR::TypeId::None;
  }
  return base_type_id;
}

static auto BaseHasOwnDestroyImpl(Context& context, SemIR::LocId loc_id,
                                  SemIR::TypeId base_type_id) -> bool;

// Determines the destroy format for a class type.
//
// Returns:
//   -   `std::nullopt`, if a toolchain error occurs (e.g. failed to look up
//       `Core.SubobjectDestroy`);
//   -   Otherwise, `DestroyFormat::NoDestroy`, in the following cases:
//       -   The class is abstract and non-partial; or
//       -   the class is a C++ type; or
//       -   any of the class's subobjects cannot be destroyed;
//   -   Otherwise, `DestroyFormat::NonTrivial`, if the class is a `choice` and
//       `query_is_symbolic`;
//   -   Otherwise, `DestroyFormat::Trivial`, if the class type's
//       `Core.Destroy.Op` is a no-op, and all of the class's subobjects have
//       trivial  destruction;
//   -   Otherwise, `DestroyFormat::NonTrivial`.
//
// `query_is_symbolic` is whether the query constant is symbolic: the same
// `query_self_const_id.is_symbolic()` that `LookupSubobjectDestroyWitness`
// branches on to defer building the witness, passed down from
// `GetDestroyFormat` so that both decisions use one predicate.
static auto GetClassDestroyFormat(Context& context, SemIR::LocId loc_id,
                                  SemIR::ClassType class_type,
                                  const SemIR::CompleteTypeInfo& complete_info,
                                  DestroyFormatWitnessContext& witness_context,
                                  bool is_partial, bool query_is_symbolic)
    -> std::optional<DestroyFormat> {
  // Abstract classes can't be destroyed.
  if (!is_partial && complete_info.IsAbstract()) {
    return DestroyFormat::NoDestroy;
  }

  auto class_info = context.classes().Get(class_type.class_id);

  // `LookupCppImpl` handles C++ types.
  if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
    return DestroyFormat::NoDestroy;
  }

  // A `choice` specific under a symbolic query is destroyable, answered
  // STRUCTURALLY rather than by the object-repr field walk below. The
  // justification is the per-specific payload rule: every INSTANTIABLE specific
  // of a payload-carrying choice passes the scalar payload allowlist
  // (`IsInSliceChoicePayloadType`), checked at the definition in
  // handle_choice.cpp and enforced at monomorphization by the
  // `CustomLayoutType` eval hook (`ChoicePayloadNotTrivialInSpecific`), so the
  // elements the field walk would check are guaranteed destroyable in every
  // specific that can actually exist. The walk itself cannot run here: under
  // symbolic arguments the repr is the dependent-layout sentinel (or a
  // partially substituted `CustomLayoutType`), which is exactly the walk that
  // fails. The answer is `NonTrivial`, never `Trivial`: it is only ever
  // consumed as a yes/no — `LookupSubobjectDestroyWitness` declines to BUILD a
  // witness for symbolic selves, and each concrete monomorphization re-derives
  // the real format from its concrete fields (a payload adapter with a user
  // `Core.Destroy` impl makes the concrete choice genuinely `NonTrivial`: the
  // field walk finds the adapter's DECLARED witness through impl lookup, so a
  // cached `Trivial` would be wrong for it). Concrete choice specifics take the
  // field walk below.
  //
  // This structural trust is valid exactly while the per-specific allowlist
  // holds and choice-payload destroy synthesis stays a placeholder (the
  // `is_choice` and `CustomLayoutType` clauses of
  // `MakeSubobjectDestroyOpBody`). When the allowlist widens past what
  // `IsInSliceChoicePayloadType` admits or real destroy synthesis lands, this
  // clause must become a real per-element witness check under the symbolic
  // arguments — and note the predicate keys on the ORIGINAL query constant
  // while the class dispatch keys on the canonical facet-or-type value:
  // unobservable while the answer is a bare yes/no, but the spot where yes/no
  // and a real per-element walk could diverge once this clause does structural
  // work.
  if (class_info.is_choice && query_is_symbolic) {
    return DestroyFormat::NonTrivial;
  }

  auto adapted_type_id =
      class_info.GetAdaptedType(context.sem_ir(), class_type.specific_id);
  if (adapted_type_id.has_value()) {
    if (auto array_type =
            context.types().TryGetAs<SemIR::ArrayType>(adapted_type_id)) {
      return GetArrayDestroyFormat(context, loc_id, *array_type,
                                   witness_context);
    }
    return witness_context.GetDestroyFormatForOneType(
        context, loc_id, context.types().GetTypeInstId(adapted_type_id));
  }

  auto object_repr_id =
      class_info.GetObjectRepr(context.sem_ir(), class_type.specific_id);

  // An abstract base doesn't implement `Core.SubobjectDestroy`: its subobject
  // is destroyed as `partial Base`, after the base's own `Core.DestroyImpl`
  // runs (docs/design/values.md, "Core.SubobjectDestroy").
  if (auto base_type_id =
          GetAbstractBaseType(context, class_info, class_type.specific_id);
      base_type_id.has_value()) {
    auto result = DestroyFormat::Trivial;
    for (const auto& field : context.struct_type_fields().Get(
             context.types()
                 .GetAs<SemIR::StructType>(object_repr_id)
                 .fields_id)) {
      auto field_type_inst_id = field.type_inst_id;
      if (field.name_id == SemIR::NameId::Base) {
        field_type_inst_id = context.types().GetTypeInstId(GetQualifiedType(
            context, base_type_id, SemIR::TypeQualifiers::Partial));
        if (BaseHasOwnDestroyImpl(context, loc_id, base_type_id)) {
          result = std::max(result, DestroyFormat::NonTrivial);
        }
      }
      auto destroy_format = witness_context.GetDestroyFormatForOneType(
          context, loc_id, field_type_inst_id);
      if (!destroy_format) {
        return std::nullopt;
      }
      if (*destroy_format == DestroyFormat::NoDestroy) {
        return DestroyFormat::NoDestroy;
      }
      result = std::max(result, *destroy_format);
    }
    return result;
  }

  return witness_context.GetDestroyFormatForOneType(
      context, loc_id, context.types().GetTypeInstId(object_repr_id));
}

// Attempts to determine the type's destroy format using its kind.
// Returns `std::nullopt` if lookup is required.
static auto TryGetDestroyFormatFromKind(SemIR::InstKind type)
    -> std::optional<DestroyFormat> {
  switch (type) {
    // Built-in types have trivial destruction.
    case SemIR::AssociatedEntityType::Kind:
    case SemIR::BoolType::Kind:
    case SemIR::BoundMethodType::Kind:
    case SemIR::CharLiteralType::Kind:
    case SemIR::CppFunctionPointerType::Kind:
    case SemIR::CppOverloadSetType::Kind:
    case SemIR::CppTemplateNameType::Kind:
    case SemIR::FacetType::Kind:
    case SemIR::FloatLiteralType::Kind:
    case SemIR::FloatType::Kind:
    case SemIR::FormType::Kind:
    case SemIR::FunctionType::Kind:
    case SemIR::FunctionTypeWithSelfType::Kind:
    case SemIR::GenericInterfaceType::Kind:
    case SemIR::GenericNamedConstraintType::Kind:
    case SemIR::IntLiteralType::Kind:
    case SemIR::IntType::Kind:
    case SemIR::NamespaceType::Kind:
    case SemIR::OverloadSetType::Kind:
    case SemIR::ParameterizedClassType::Kind:
    case SemIR::PointerType::Kind:
    case SemIR::SpecificConstant::Kind:
    case SemIR::StructuralRequirementType::Kind:
    case SemIR::TupleAccess::Kind:
    case SemIR::UnboundElementType::Kind:
      return DestroyFormat::Trivial;
    // A dependent type constructor calls that cannot be resolved under the
    // generic context.
    case SemIR::Call::Kind:
      return DestroyFormat::NoDestroy;
    // Symbolic facets of type `type`. Such symbolic values can't be
    // destroyed.
    case SemIR::ImplWitnessAccess::Kind:
    case SemIR::PackElement::Kind:
    case SemIR::SymbolicBinding::Kind:
      return DestroyFormat::NoDestroy;

    // We can't work it out from the kind alone.
    default:
      return std::nullopt;
  }
}

// Determines the destroy format for `Self`.
//
// Types that return `DestroyFormat::Trivial` have trivial destruction, should
// have a no-op for `Core.SubobjectDestroy.Op`, and must implement
// `Core.TrivialDestroy`. Types that return `DestroyFormat::NonTrivial` can't
// implement `TrivialDestroy`, and their `SubobjectDestroy.Op` might require
// some non-trivial work. Types that return `DestroyFormat::NoDestroy` must not
// implement `SubobjectDestroy`.
//
// This function returns `std::nullopt` if a toolchain error occurred (e.g.
// failed to look up `Core.SubobjectDestroy`).
//
// Note that this algorithm is recursive because we haven't found a clean and
// simple way to make it iterative. The algorithm determines a type's destroy
// format by looking up the definitions for its subobjects, and deriving the
// answer from those. Best-case lookup for a non-trivial type happens when all
// of its subobjects' types to have already generated witnesses for
// `Core.SubobjectDestroy` and `Core.Destroy`, as this is constant lookup.
// Worst-case lookup for a non-trivial type happens when none of its subobjects'
// types have generated witnesses, as this could end up with a substantial
// amount of recursion.
static auto GetDestroyFormat(Context& context, SemIR::LocId loc_id,
                             SemIR::ConstantId query_self_const_id)
    -> std::optional<DestroyFormat> {
  auto inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));

  auto inst = context.insts().Get(inst_id);
  if (context.types().IsConstrainedFacetType(inst.type_id())) {
    // The value's type is a symbolic constrained facet. We don't provide a
    // custom witness for constrained facets. The witness must be found in the
    // constraints by impl lookup.
    CARBON_CHECK(query_self_const_id.is_symbolic());
    return DestroyFormat::NoDestroy;
  }

  if (auto early_exit = TryGetDestroyFormatFromKind(inst.kind())) {
    return early_exit;
  }

  // Incomplete types cannot be destroyed because we don't know anything about
  // them.
  auto type_id = context.types().GetTypeIdForTypeInstId(inst_id);
  if (!TryToCompleteType(context, type_id, loc_id)) {
    return DestroyFormat::NoDestroy;
  }

  auto witness_prep =
      DestroyFormatWitnessContext::PrepareForLookup(context, loc_id);
  if (!witness_prep) {
    return std::nullopt;
  }

  CARBON_KIND_SWITCH(inst) {
    case CARBON_KIND(SemIR::ArrayType array_type): {
      return GetArrayDestroyFormat(context, loc_id, array_type, *witness_prep);
    }
    case CARBON_KIND(SemIR::ClassType class_type): {
      return GetClassDestroyFormat(
          context, loc_id, class_type,
          context.types().GetCompleteTypeInfo(type_id), *witness_prep,
          /*is_partial=*/false, query_self_const_id.is_symbolic());
    }
    case CARBON_KIND(SemIR::ConstType const_type): {
      return witness_prep->GetDestroyFormatForOneType(context, loc_id,
                                                      const_type.inner_id);
    }
    case CARBON_KIND(SemIR::MaybeUnformedType maybe_unformed_type): {
      return witness_prep->GetDestroyFormatForOneType(
          context, loc_id, maybe_unformed_type.inner_id);
    }
    case CARBON_KIND(SemIR::PartialType partial_type): {
      // In contrast with something like `const`, need to treat the inner
      // class differently based on the `partial` modifier.
      auto class_type =
          context.insts().GetAs<SemIR::ClassType>(partial_type.inner_id);
      return GetClassDestroyFormat(
          context, loc_id, class_type,
          context.types().GetCompleteTypeInfo(type_id), *witness_prep,
          /*is_partial=*/true, query_self_const_id.is_symbolic());
    }
    case CARBON_KIND(SemIR::StructType struct_type): {
      return GetStructDestroyFormat(
          context, loc_id,
          context.struct_type_fields().Get(struct_type.fields_id),
          *witness_prep);
    }
    case CARBON_KIND(SemIR::CustomLayoutType custom_layout_type): {
      // A native custom-layout type is the payload region of a
      // payload-carrying choice, whose fields are restricted to trivially
      // destructible payload tuples at completion time, or the object
      // representation of a native `union`, whose fields are restricted to
      // trivially destructible and copyable types; mirror the struct handling
      // over the overlapping fields. (C++ imported classes don't get here:
      // `GetClassDestroyFormat` returns early for C++ scopes.)
      return GetStructDestroyFormat(
          context, loc_id,
          context.struct_type_fields().Get(custom_layout_type.fields_id),
          *witness_prep);
    }
    case SemIR::TupleType::Kind: {
      return GetTupleDestroyFormat(context, loc_id,
                                   context.types().GetAsTypeInstId(inst_id),
                                   *witness_prep);
    }
    case CARBON_KIND(SemIR::PackType pack_type): {
      // A pack segment of a tuple type whose arity a specific knows, such as
      // the one element `⟬each T⟭` of `(... each T)`. Its elements are the
      // tuple's elements, each destroyed by its own type, so it is destroyed as
      // an element of the scalar component's type is: `each T`, a symbolic
      // facet of the pack's facet type (docs/design/variadics.md, "Iterative
      // typechecking of pack expansions"). The pack index and element this
      // forms are in the discarded block of `PrepareForLookup`.
      auto element_type_id = GetPackElementType(context, loc_id, pack_type);
      return witness_prep->GetDestroyFormatForOneType(
          context, loc_id, context.types().GetTypeInstId(element_type_id));
    }
    default: {
      CARBON_FATAL("Unexpected type for `GetDestroyFormat`: {}", inst.kind());
    }
  }
}

// Returns true if the interface is the given core interface (such as
// `Core.Destroy`) in the given (possibly imported) IR: the read-only, per-file
// mirror of `GetCoreInterface` — the `core_interface` tag is assigned only to
// interfaces declared in package Core (handle_interface.cpp) and propagates
// through import (import_ref.cpp), and the Core-package parent-scope and
// identifier checks match `GetCoreInterface`'s.
static auto IsCoreInterfaceInFile(const SemIR::File& sem_ir,
                                  SemIR::InterfaceId interface_id,
                                  SemIR::CoreInterface core_interface) -> bool {
  if (!interface_id.has_value()) {
    // An error occurred when type-checking the impl (the same skip
    // `ImportImplFilter::IsRelevantImpl` applies).
    return false;
  }
  const auto& interface = sem_ir.interfaces().Get(interface_id);
  return interface.core_interface == core_interface &&
         sem_ir.name_scopes().IsCorePackage(interface.parent_scope_id) &&
         interface.name_id.AsIdentifierId().has_value();
}

// Returns true if `interface_id` in `sem_ir` is `Core.DestroyImpl`, the
// declared-destructor interface, which is not a `CoreInterface` kind (the
// custom witnesses serve `SubobjectDestroy` and `TrivialDestroyImpl`), so
// unlike `IsCoreInterfaceInFile` there is no per-interface tag to read. The
// name is compared as a string through the IR's OWN identifier store: a
// `NameId` is an index into its compilation unit's `SharedValueStores`, so the
// check unit's `CoreIdentifierCache` id means nothing in an imported IR.
static auto IsCoreDestroyImplInFile(const SemIR::File& sem_ir,
                                    SemIR::InterfaceId interface_id) -> bool {
  if (!interface_id.has_value()) {
    return false;
  }
  const auto& interface = sem_ir.interfaces().Get(interface_id);
  if (!sem_ir.name_scopes().IsCorePackage(interface.parent_scope_id)) {
    return false;
  }
  auto identifier_id = interface.name_id.AsIdentifierId();
  return identifier_id.has_value() && sem_ir.identifiers().Get(identifier_id) ==
                                          CoreIdentifier::DestroyImpl.name();
}

// Returns true if the given impl of `sem_ir` is declared in package `Core`. Any
// file can hold impls of the prelude, as imports.
static auto IsDeclaredInCore(const SemIR::File& sem_ir, const SemIR::Impl& impl)
    -> bool {
  return SemIR::GetCanonicalFileAndInstId(&sem_ir, impl.first_decl_id())
             .first->package_id() == PackageNameId::Core;
}

// Returns true if a user-declared `impl` of `Core.Destroy` covers the given
// class (`self_const_id` is the class type's constant in this file). This
// mirrors, read-only, the impl population the destroy lookup's candidate
// collection draws from (`CollectCandidateImplsForQuery`,
// check/impl_lookup.cpp): the local impl store PLUS every imported IR's impl
// store. The collection materializes relevant imported impls with
// `ImportId` and then matches them through the local store's canonical
// constants; this scan needs only existence — no witness — so it matches
// each imported store in place and materializes nothing:
//   - interface identity across IRs by `IsCoreDestroyImplInFile` above;
//   - self identity across IRs by canonical defining declaration: two class
//     types in different IRs denote the same class iff their defining decls
//     canonicalize to the same (file, inst) pair (`GetCanonicalFileAndInstId`,
//     sem_ir/import_ir.cpp) — the identity import deduplication itself
//     verifies (`VerifySameCanonicalImportIRInst`).
// Divergences from the collection, both in the conservative (non-trivial)
// direction: ALL import IRs are walked, a superset of its orphan-rule-filtered
// `FindAssociatedImportIRs` set; and a symbolic impl self that is NOT a class
// type (a blanket `impl forall [T: type] T as Destroy`, local or imported) is
// treated as covering without a structure match. A symbolic self that IS a
// class type — `impl forall [T] MyBox(T) as Destroy`, or the prelude's in-class
// `impl as Destroy` of `Core.Buf(T)` — is keyed on its class exactly like a
// concrete self: a specific of another class is never this class, so it does
// not cover it. Applying the shortcut to EVERY symbolic self would let
// `Buf(T)`'s impl, which is in every file's import set through the prelude, put
// every class outside the trivially-destructible set (`i32` included, since it
// is the class `Int(32)`), breaking the union field rule and the C++ export
// predicate. Known same-file ordering hole: an impl textually after the class's
// first clang completion is not yet in the local store when this scan runs,
// where real lookup would poison and diagnose the use-before-declaration.
//
// This is the EXPORT predicate's scan, deliberately broader than the destroy
// lookup's own yield (`GetDestroyFormatForOneType`, which asks impl lookup for
// the one `Destroy` impl a class uses): a class covered by any user `Destroy`
// impl, blanket or class-keyed, declares destruction work and stays out of the
// trivially-destructible set, so the exported record's triviality is identical
// across the defining and importing TUs. A class-keyed user impl is selected by
// destroy lookup and its `Op` runs at scope exit; the synthesized
// `SubobjectDestroy.Op` of a choice or union holding such a class is still a
// placeholder (the `is_choice` and `CustomLayoutType` clauses in
// `MakeSubobjectDestroyOpBody`), which runs no member destructors.
//
// With `outside_core_only`, impls declared in package `Core` do not count, as
// for `HasClassKeyedImpl`.
static auto HasUserDestroyImpl(Context& context, SemIR::ClassType class_type,
                               const SemIR::Class& class_info,
                               bool outside_core_only) -> bool {
  // The local store: impls declared in this file, plus any already
  // materialized here from imports (whose classes are deduplicated into this
  // file's class store, so `class_id` identity holds for them too).
  bool in_core = context.sem_ir().package_id() == PackageNameId::Core;
  for (auto [_, impl] : context.impls().enumerate()) {
    if ((outside_core_only && in_core) ||
        !IsCoreDestroyImplInFile(context.sem_ir(),
                                 impl.interface.interface_id)) {
      continue;
    }
    if (context.insts().GetImportSource(impl.first_decl_id()).has_value()) {
      // Materialized from an import; classified by its defining file below
      // (the prelude's blanket `no_op` impl is skipped there).
      continue;
    }
    auto impl_self_const_id = context.constant_values().Get(impl.self_id);
    if (!impl_self_const_id.has_value()) {
      continue;
    }
    if (auto impl_self_class_type = context.insts().TryGetAs<SemIR::ClassType>(
            context.constant_values().GetInstId(impl_self_const_id))) {
      // Class-keyed: concrete, or a symbolic specific of the class.
      if (impl_self_class_type->class_id == class_type.class_id) {
        return true;
      }
      continue;
    }
    if (impl_self_const_id.is_symbolic()) {
      // A blanket impl covers every class, except the prelude's own `impl
      // forall [T: SubobjectDestroy] T as DestroyImpl`, whose `Op` is a
      // `no_op`.
      if (in_core) {
        continue;
      }
      return true;
    }
  }

  // The imported stores, matched in place. The queried class's canonical
  // identity is its defining file and declaration.
  std::pair<const SemIR::File*, SemIR::InstId> class_canonical = {
      nullptr, SemIR::InstId::None};
  if (class_info.first_owning_decl_id.has_value()) {
    class_canonical = SemIR::GetCanonicalFileAndInstId(
        &context.sem_ir(), class_info.first_owning_decl_id);
  }
  for (const auto& import_ir : context.import_irs().values()) {
    // Skips the `Local` slot, whose impls are the local store above, and the
    // slots without a file, such as `Cpp`; C++ code cannot declare a
    // `Core.Destroy` impl.
    if (import_ir.sem_ir == nullptr || import_ir.sem_ir == &context.sem_ir()) {
      continue;
    }
    const auto& import_sem_ir = *import_ir.sem_ir;
    for (auto [_, impl] : import_sem_ir.impls().enumerate()) {
      if (!IsCoreDestroyImplInFile(import_sem_ir,
                                   impl.interface.interface_id)) {
        continue;
      }
      bool impl_in_core = IsDeclaredInCore(import_sem_ir, impl);
      if (outside_core_only && impl_in_core) {
        continue;
      }
      auto impl_self_const_id =
          import_sem_ir.constant_values().Get(impl.self_id);
      if (!impl_self_const_id.has_value()) {
        continue;
      }
      auto self_inst_id =
          import_sem_ir.constant_values().GetInstId(impl_self_const_id);
      auto self_class_type =
          import_sem_ir.insts().TryGetAs<SemIR::ClassType>(self_inst_id);
      if (!self_class_type) {
        if (impl_self_const_id.is_symbolic()) {
          // A blanket impl covers every class, except the prelude's `no_op`
          // default.
          if (impl_in_core) {
            continue;
          }
          return true;
        }
        // A concrete non-class self (a tuple, a pointer, ...) is not a class.
        continue;
      }
      if (class_canonical.first == nullptr) {
        // A class without an owning declaration cannot be named by an
        // imported impl; only the blanket case above can cover it.
        continue;
      }
      // A class-typed impl self — concrete or a symbolic specific — covers
      // the class iff its defining declaration canonicalizes to the queried
      // class's.
      const auto& impl_class =
          import_sem_ir.classes().Get(self_class_type->class_id);
      if (!impl_class.first_owning_decl_id.has_value()) {
        continue;
      }
      if (SemIR::GetCanonicalFileAndInstId(&import_sem_ir,
                                           impl_class.first_owning_decl_id) ==
          class_canonical) {
        return true;
      }
    }
  }
  return false;
}

// Returns true if a declared `impl` of the given core interface covers the
// given class: an impl whose self is a `ClassType` of the same class —
// concrete, or a symbolic specific of it (`impl forall [T] MyBox(T) as Copy`
// covers a `MyBox(i32)` field; `impl as Destroy` inside `class Buf(T)` covers
// `Buf(i32)`). Class-keyed, deliberately NOT `HasUserDestroyImpl`'s
// symbolic-self shortcut: the prelude declares several blanket `Core.Copy`
// impls (`T*`, `const T`, `Int(N)`, `Optional(T)`, ...), so "any
// symbolic-self impl in scope" would disqualify every class.
//
// With `outside_core_only`, impls declared in package `Core` do not count —
// the package of the DECLARING file is the trust boundary of the union field
// rule (docs/design/unions.md, "Trivially destructible and trivially copyable
// types", 0.1 note): the prelude's `Copy` impls over trivially destructible
// shapes are bitwise by construction, so only impls declared by the program
// count as user-provided, bodied or builtin alike. Otherwise the prelude's
// impls count too, such as the one through which `Core.Buf(T)` frees its
// block. Walks the same two impl
// populations as `HasUserDestroyImpl`: the local store, where an impl that
// import materialized here (its first declaration has an import source; its
// `parent_scope_id` is `None`, so a scope-based test would misclassify it)
// is skipped because its defining file classifies it in the imported leg; and
// every imported IR's store, matched in place by canonical defining
// declaration — read-only, materializing nothing (`ImportId` would add
// `import_ref`s to every file that destroys a class).
static auto HasClassKeyedImpl(Context& context, SemIR::ClassType class_type,
                              SemIR::CoreInterface core_interface,
                              bool outside_core_only) -> bool {
  const auto& class_info = context.classes().Get(class_type.class_id);

  // The local store: impls declared in this file.
  if (!outside_core_only ||
      context.sem_ir().package_id() != PackageNameId::Core) {
    for (auto [_, impl] : context.impls().enumerate()) {
      if (!impl.interface.interface_id.has_value() ||
          GetCoreInterface(context, impl.interface.interface_id) !=
              core_interface) {
        continue;
      }
      if (context.insts().GetImportSource(impl.first_decl_id()).has_value()) {
        // Materialized from an import; classified by its defining file below.
        continue;
      }
      auto impl_self_const_id = context.constant_values().Get(impl.self_id);
      if (!impl_self_const_id.has_value()) {
        continue;
      }
      auto impl_self_class_type = context.insts().TryGetAs<SemIR::ClassType>(
          context.constant_values().GetInstId(impl_self_const_id));
      if (impl_self_class_type &&
          impl_self_class_type->class_id == class_type.class_id) {
        return true;
      }
    }
  }

  // The imported stores, matched in place. The queried class's canonical
  // identity is its defining file and declaration.
  if (!class_info.first_owning_decl_id.has_value()) {
    // A class without an owning declaration cannot be named by an imported
    // impl.
    return false;
  }
  auto class_canonical = SemIR::GetCanonicalFileAndInstId(
      &context.sem_ir(), class_info.first_owning_decl_id);
  for (const auto& import_ir : context.import_irs().values()) {
    // Skips the `Local` slot, whose impls are the local store above, and the
    // slots without a file, such as `Cpp`; C++ code cannot declare an impl of
    // a `Core` interface.
    if (import_ir.sem_ir == nullptr || import_ir.sem_ir == &context.sem_ir()) {
      continue;
    }
    const auto& import_sem_ir = *import_ir.sem_ir;
    for (auto [_, impl] : import_sem_ir.impls().enumerate()) {
      if (!IsCoreInterfaceInFile(import_sem_ir, impl.interface.interface_id,
                                 core_interface)) {
        continue;
      }
      if (outside_core_only && IsDeclaredInCore(import_sem_ir, impl)) {
        // The prelude's impls are inside the trust boundary.
        continue;
      }
      auto impl_self_const_id =
          import_sem_ir.constant_values().Get(impl.self_id);
      if (!impl_self_const_id.has_value()) {
        continue;
      }
      auto self_class_type = import_sem_ir.insts().TryGetAs<SemIR::ClassType>(
          import_sem_ir.constant_values().GetInstId(impl_self_const_id));
      if (!self_class_type) {
        continue;
      }
      const auto& impl_class =
          import_sem_ir.classes().Get(self_class_type->class_id);
      if (!impl_class.first_owning_decl_id.has_value()) {
        continue;
      }
      if (SemIR::GetCanonicalFileAndInstId(&import_sem_ir,
                                           impl_class.first_owning_decl_id) ==
          class_canonical) {
        return true;
      }
    }
  }
  return false;
}

// If `type_id` is an aggregate that is not a class, adds the types of its parts
// to `worklist` and returns true.
static auto AddPartsOfAggregate(Context& context, SemIR::TypeId type_id,
                                llvm::SmallVectorImpl<SemIR::TypeId>& worklist)
    -> bool {
  auto add_type = [&](SemIR::TypeInstId type_inst_id) {
    worklist.push_back(context.types().GetTypeIdForTypeInstId(type_inst_id));
  };
  auto add_fields = [&](SemIR::StructTypeFieldsId fields_id) {
    for (const auto& field : context.struct_type_fields().Get(fields_id)) {
      add_type(field.type_inst_id);
    }
  };
  auto inst = context.types().GetAsInst(type_id);
  CARBON_KIND_SWITCH(inst) {
    case CARBON_KIND(SemIR::ArrayType array_type): {
      add_type(array_type.element_type_inst_id);
      return true;
    }
    case CARBON_KIND(SemIR::ConstType const_type): {
      add_type(const_type.inner_id);
      return true;
    }
    case CARBON_KIND(SemIR::MaybeUnformedType maybe_unformed_type): {
      add_type(maybe_unformed_type.inner_id);
      return true;
    }
    case CARBON_KIND(SemIR::StructType struct_type): {
      add_fields(struct_type.fields_id);
      return true;
    }
    case CARBON_KIND(SemIR::CustomLayoutType custom_layout_type): {
      // The object representation of a native `union`, or a choice payload
      // region.
      add_fields(custom_layout_type.fields_id);
      return true;
    }
    case CARBON_KIND(SemIR::TupleType tuple_type): {
      llvm::append_range(
          worklist, context.types().GetBlockAsTypeIds(context.inst_blocks().Get(
                        tuple_type.type_elements_id)));
      return true;
    }
    default:
      return false;
  }
}

// Returns the type that stores an object of a class: the adapted type, or else
// the object representation.
static auto GetAdaptedTypeOrObjectRepr(Context& context,
                                       SemIR::ClassType class_type)
    -> SemIR::TypeId {
  const auto& class_info = context.classes().Get(class_type.class_id);
  auto adapted_type_id =
      class_info.GetAdaptedType(context.sem_ir(), class_type.specific_id);
  return adapted_type_id.has_value()
             ? adapted_type_id
             : class_info.GetObjectRepr(context.sem_ir(),
                                        class_type.specific_id);
}

auto HasNonTrivialUserCopyImpl(Context& context, SemIR::TypeId type_id)
    -> bool {
  // Iterative worklist, mirroring `IsTriviallyDestructible`'s walk through
  // arrays, adapters, object representations and aggregates; a class found
  // anywhere in the shape is checked for a user `Core.Copy` impl.
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto current_id = worklist.pop_back_val();
    if (AddPartsOfAggregate(context, current_id, worklist)) {
      continue;
    }
    auto class_type = context.types().TryGetAs<SemIR::ClassType>(current_id);
    if (!class_type) {
      // Scalars, pointers and everything else contain no class.
      continue;
    }
    if (HasClassKeyedImpl(context, *class_type, SemIR::CoreInterface::Copy,
                          /*outside_core_only=*/true)) {
      return true;
    }
    auto object_repr_id = GetAdaptedTypeOrObjectRepr(context, *class_type);
    if (!object_repr_id.has_value() || !object_repr_id.is_concrete()) {
      // Not a shape this walk knows; the destructible half rejects it.
      continue;
    }
    worklist.push_back(object_repr_id);
  }
  return false;
}

// Returns whether an object of the class is copied by an `impl` of `Core.Copy`
// that is declared outside of package `Core`.
static auto IsCopiedByUserImpl(Context& context, SemIR::LocId loc_id,
                               SemIR::ClassType class_type) -> bool {
  // Most classes have no such impl, and need no lookup.
  if (!HasClassKeyedImpl(context, class_type, SemIR::CoreInterface::Copy,
                         /*outside_core_only=*/true)) {
    return false;
  }

  // The impl can be for another specific of the class.
  auto copy_id = GetCoreInterfaceId(context, loc_id, CoreIdentifier::Copy);
  if (!copy_id.has_value()) {
    return false;
  }
  auto witnesses_id = LookupImplWitness(
      context, loc_id,
      context.types().GetConstantId(
          GetClassType(context, class_type.class_id, class_type.specific_id)),
      GetInterfaceType(context, copy_id, SemIR::SpecificId::None)
          .AsConstantId(),
      /*diagnose=*/false);
  if (!witnesses_id.has_value() || witnesses_id.has_error_value()) {
    return false;
  }
  auto witness = context.insts().TryGetAs<SemIR::ImplWitness>(
      context.constant_values().GetConstantInstId(
          context.inst_blocks().Get(witnesses_id.inst_block_id()).front()));
  if (!witness) {
    return false;
  }
  auto impl_id = context.insts()
                     .GetAs<SemIR::ImplWitnessTable>(witness->witness_table_id)
                     .impl_id;
  return !IsDeclaredInCore(context.sem_ir(), context.impls().Get(impl_id));
}

// What impl lookup finds for `Base as Core.DestroyImpl`.
enum class BaseDestroyImpl : uint8_t {
  // An impl declared outside `Core`: the base class's own.
  Own,
  // The prelude's blanket `no_op` impl.
  Core,
  // No impl. An abstract class doesn't satisfy the prelude's blanket impl,
  // which requires `Core.SubobjectDestroy`.
  None,
};

static auto LookupBaseDestroyImpl(Context& context, SemIR::LocId loc_id,
                                  SemIR::InterfaceId destroy_impl_id,
                                  SemIR::TypeId base_type_id)
    -> BaseDestroyImpl {
  auto base_class_type = context.types().GetAs<SemIR::ClassType>(base_type_id);
  const auto& base_class_info = context.classes().Get(base_class_type.class_id);
  bool is_abstract = base_class_info.inheritance_kind ==
                     SemIR::Class::InheritanceKind::Abstract;
  // Most classes have no impl of their own, and need no lookup.
  if (!HasUserDestroyImpl(context, base_class_type, base_class_info,
                          /*outside_core_only=*/false)) {
    return is_abstract ? BaseDestroyImpl::None : BaseDestroyImpl::Core;
  }
  auto witnesses_id = LookupImplWitness(
      context, loc_id, context.types().GetConstantId(base_type_id),
      GetInterfaceType(context, destroy_impl_id, SemIR::SpecificId::None)
          .AsConstantId(),
      /*diagnose=*/false);
  if (!witnesses_id.has_value() || witnesses_id.has_error_value()) {
    return BaseDestroyImpl::None;
  }
  auto witness = context.insts().TryGetAs<SemIR::ImplWitness>(
      context.constant_values().GetConstantInstId(
          context.inst_blocks().Get(witnesses_id.inst_block_id()).front()));
  if (!witness) {
    return BaseDestroyImpl::Core;
  }
  auto impl_id = context.insts()
                     .GetAs<SemIR::ImplWitnessTable>(witness->witness_table_id)
                     .impl_id;
  return IsDeclaredInCore(context.sem_ir(), context.impls().Get(impl_id))
             ? BaseDestroyImpl::Core
             : BaseDestroyImpl::Own;
}

// Returns whether the base class `base_type_id` has a `Core.DestroyImpl` of its
// own for this specific: an impl that impl lookup finds for it and that isn't
// the prelude's. When a concrete query finds no impl at all, as for an abstract
// class without one, the query is also poisoned as one that found no impl, so
// that an `impl` declared later in the file that would be found is diagnosed
// at the end of the file (docs/design/generics/details.md, "Declaring
// implementations": an `impl` that matches a query must be declared before the
// query). A query that finds the prelude's impl was poisoned by the lookup that
// found it, or by the lookup of the base's destroy format.
static auto BaseHasOwnDestroyImpl(Context& context, SemIR::LocId loc_id,
                                  SemIR::TypeId base_type_id) -> bool {
  auto destroy_impl_id =
      GetCoreInterfaceId(context, loc_id, CoreIdentifier::DestroyImpl);
  if (!destroy_impl_id.has_value()) {
    return false;
  }
  auto found =
      LookupBaseDestroyImpl(context, loc_id, destroy_impl_id, base_type_id);
  if (found == BaseDestroyImpl::None &&
      context.types().GetConstantId(base_type_id).is_concrete()) {
    SemIR::LookupImplWitness query = {
        .type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
        .query_self_inst_id = context.types().GetTypeInstId(base_type_id),
        .query_specific_interface_id = context.specific_interfaces().Add(
            {.interface_id = destroy_impl_id,
             .specific_id = SemIR::SpecificId::None})};
    auto& poisoned = context.poisoned_concrete_impl_lookup_queries();
    if (llvm::none_of(poisoned, [&](const auto& poison) {
          return !poison.witness_id.has_value() &&
                 poison.query.query_self_inst_id == query.query_self_inst_id &&
                 poison.query.query_specific_interface_id ==
                     query.query_specific_interface_id;
        })) {
      poisoned.push_back({.loc_id = loc_id,
                          .query = query,
                          .witness_id = SemIR::ConstantId::None});
    }
  }
  return found == BaseDestroyImpl::Own;
}

auto HasTrivialClassShapeForExport(const SemIR::Class& class_info) -> bool {
  return !class_info.base_id.has_value() &&
         !class_info.vtable_decl_id.has_value() && !class_info.is_dynamic &&
         class_info.inheritance_kind != SemIR::Class::InheritanceKind::Abstract;
}

auto IsTriviallyDestructible(Context& context, SemIR::TypeId type_id) -> bool {
  // Iterative worklist (upstream lint forbids recursive call chains,
  // misc-no-recursion). Every type popped must itself be trivially
  // destructible; aggregate arms push their element types. Value types are
  // finite, so the walk terminates without a visited set.
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto current_id = worklist.pop_back_val();
    auto inst = context.types().GetAsInst(current_id);
    // A zero element array is always trivially destructible, matching
    // `GetArrayDestroyFormat`.
    if (auto array_type = inst.TryAs<SemIR::ArrayType>();
        array_type &&
        context.sem_ir().GetZExtIntValue(array_type->bound_id) == 0) {
      continue;
    }
    if (AddPartsOfAggregate(context, current_id, worklist)) {
      continue;
    }
    CARBON_KIND_SWITCH(inst) {
      case CARBON_KIND(SemIR::ClassType class_type): {
        const auto& class_info = context.classes().Get(class_type.class_id);
        // A C++-owned class is destroyed by its imported C++ destructor
        // (`BuildCppSubobjectDestroyWitness` in cpp/impl_lookup.cpp); never
        // assume
        // triviality for it.
        if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
          return false;
        }
        // Choice types have their own destroy handling
        // (`GetClassDestroyFormat`'s choice clause); leave them non-trivial
        // here.
        if (class_info.is_choice) {
          return false;
        }
        // A nested class field passes the same shape gate as the exported class
        // itself (nested classes qualify under the same predicate): a base, a
        // vtable, or a dynamic/abstract class is not admitted here even where
        // its destruction would reduce to its members'.
        if (!HasTrivialClassShapeForExport(class_info)) {
          return false;
        }
        auto object_repr_id =
            class_info.GetAdaptedType(context.sem_ir(), class_type.specific_id);
        // The `Core.DestroyImpl` impls of `Core.Array` in the prelude only
        // destroy the elements, so without an impl that the program declares,
        // an array is as trivially destructible as its elements are.
        bool is_array = object_repr_id.has_value() &&
                        context.types().Is<SemIR::ArrayType>(object_repr_id);
        if (HasUserDestroyImpl(context, class_type, class_info,
                               /*outside_core_only=*/is_array)) {
          return false;
        }
        // Walk into the adapted type or the object representation — the
        // same dispatch `GetClassDestroyFormat` uses for its member walk.
        if (!object_repr_id.has_value()) {
          object_repr_id = class_info.GetObjectRepr(context.sem_ir(),
                                                    class_type.specific_id);
        }
        if (!object_repr_id.has_value() || !object_repr_id.is_concrete()) {
          return false;
        }
        worklist.push_back(object_repr_id);
        continue;
      }

      case SemIR::BoolType::Kind:
      case SemIR::FloatType::Kind:
      case SemIR::IntLiteralType::Kind:
      case SemIR::IntType::Kind:
      case SemIR::PointerType::Kind:
        // The scalar kinds that `TryGetDestroyFormatFromKind` finds trivial.
        continue;

      default:
        // Everything else (facet types, symbolic types, function types, ...)
        // is not known to be trivially destructible; callers keep their
        // conservative path. Deliberately narrower than
        // `TryGetDestroyFormatFromKind`: the non-object types it also
        // classifies as trivial (`type`, facet types, `FormType`) cannot be
        // object fields of an exported class.
        return false;
    }
  }
  return true;
}

auto IsTriviallyCopyable(Context& context, SemIR::LocId loc_id,
                         SemIR::TypeId type_id) -> bool {
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto current_id = worklist.pop_back_val();
    if (AddPartsOfAggregate(context, current_id, worklist)) {
      continue;
    }
    auto inst = context.types().GetAsInst(current_id);
    auto class_type = inst.TryAs<SemIR::ClassType>();
    if (!class_type) {
      if (TryGetDestroyFormatFromKind(inst.kind()) != DestroyFormat::Trivial) {
        return false;
      }
      continue;
    }

    const auto& class_info = context.classes().Get(class_type->class_id);
    const auto& scope = context.name_scopes().Get(class_info.scope_id);
    if (scope.is_cpp_scope()) {
      const auto* tag_decl = cast<clang::TagDecl>(
          context.clang_decls().Get(scope.clang_decl_context_id()).decl());
      auto& ast_context = context.ast_context();
      clang::QualType cpp_type = ast_context.getCanonicalTagType(tag_decl);
      if (!cpp_type.isTriviallyCopyableType(ast_context)) {
        return false;
      }
      continue;
    }

    auto object_repr_id = GetAdaptedTypeOrObjectRepr(context, *class_type);
    if (!object_repr_id.has_value() || !object_repr_id.is_concrete()) {
      return false;
    }
    // As in `IsTriviallyDestructible`, the impls of `Core.Array` only destroy
    // the elements. Most classes have no other impl, and need no lookup. If
    // there is one, it can be for another specific of the class.
    bool is_array = context.types().Is<SemIR::ArrayType>(object_repr_id);
    if (HasUserDestroyImpl(context, *class_type, class_info,
                           /*outside_core_only=*/is_array) &&
        HasTrivialDestruction(context, loc_id, current_id) != true) {
      return false;
    }
    if (IsCopiedByUserImpl(context, loc_id, *class_type)) {
      return false;
    }
    // The payload of a choice is copied as bytes and not destroyed, whatever
    // its type is.
    if (!class_info.is_choice) {
      worklist.push_back(object_repr_id);
    }
  }
  return true;
}

// Destroys `base_id`, a base subobject, as `partial Base`
// (docs/design/values.md, "Core.SubobjectDestroy"): runs the base class's own
// `Core.DestroyImpl`, if it has one, then `SelfDestruct` on the subobject as
// `partial Base`. The prelude can't yet pass `DestroyImpl` from `partial T` to
// `T`, which docs/design/values.md, "Core.Destroy", describes, so the base's
// own impl is called here. `partial Base` implements `Core.SubobjectDestroy`
// even where an abstract `Base` does not.
//
// `base_id` has the type `Base`, or `partial Base` when the object being
// destroyed is itself `partial`, so it is viewed as each of `Base` and
// `partial Base` in turn.
static auto DestroyBaseAsPartial(Context& context, SemIR::LocId loc_id,
                                 SemIR::InstId base_id,
                                 SemIR::TypeId base_type_id) -> void {
  auto view_as = [&](SemIR::TypeId type_id) {
    if (context.insts().Get(base_id).type_id() == type_id) {
      return base_id;
    }
    return AddInst<SemIR::AsCompatible>(
        context, loc_id, {.type_id = type_id, .source_id = base_id});
  };
  if (BaseHasOwnDestroyImpl(context, loc_id, base_type_id)) {
    DiscardExpr(context, BuildUnaryOperator(
                             context, loc_id,
                             {.interface_name = CoreIdentifier::DestroyImpl},
                             view_as(base_type_id)));
  }
  auto partial_id = view_as(
      GetQualifiedType(context, base_type_id, SemIR::TypeQualifiers::Partial));
  auto self_destruct_call = BuildSelfDestructCall(context, partial_id);
  if (self_destruct_call.has_value()) {
    DiscardExpr(context, self_destruct_call);
  }
}

// Returns the Carbon class type of the base subobject `base_id` if it is to be
// destroyed by `DestroyBaseAsPartial`: when its class is abstract
// (`abstract_base_type_id`), or when it has the type `partial Base`. A C++ base
// is destroyed by C++. Otherwise returns `None`, and the base is destroyed by
// `SelfDestruct[Base]`, which runs the same impls.
static auto TryGetBaseDestroyedAsPartial(Context& context,
                                         SemIR::InstId base_id,
                                         SemIR::TypeId abstract_base_type_id)
    -> SemIR::TypeId {
  if (abstract_base_type_id.has_value()) {
    return abstract_base_type_id;
  }
  auto partial_type = context.types().TryGetAs<SemIR::PartialType>(
      context.insts().Get(base_id).type_id());
  if (!partial_type) {
    return SemIR::TypeId::None;
  }
  auto base_type_id =
      context.types().GetTypeIdForTypeInstId(partial_type->inner_id);
  auto base_class_type =
      context.types().TryGetAs<SemIR::ClassType>(base_type_id);
  if (!base_class_type ||
      context.name_scopes()
          .Get(context.classes().Get(base_class_type->class_id).scope_id)
          .is_cpp_scope()) {
    return SemIR::TypeId::None;
  }
  return base_type_id;
}

// Calls `SelfDestruct(ref self.<field>)` for a field in a `StructType`. The
// `.base` field is destroyed by `DestroyBaseAsPartial` where
// `TryGetBaseDestroyedAsPartial` says so. `abstract_base_type_id` is the type
// of an abstract base.
static auto DestroyStructFields(
    Context& context, SemIR::LocId loc_id, SemIR::InstId callee_self_param_id,
    llvm::ArrayRef<SemIR::StructTypeField> struct_fields,
    SemIR::TypeId abstract_base_type_id = SemIR::TypeId::None) -> void {
  for (auto i = static_cast<std::int64_t>(struct_fields.size()) - 1; i >= 0;
       --i) {
    auto member_id = PerformMemberAccess(context, loc_id, callee_self_param_id,
                                         struct_fields[i].name_id);
    if (struct_fields[i].name_id == SemIR::NameId::Base) {
      if (auto base_type_id = TryGetBaseDestroyedAsPartial(
              context, member_id, abstract_base_type_id);
          base_type_id.has_value()) {
        DestroyBaseAsPartial(context, loc_id, member_id, base_type_id);
        continue;
      }
    }
    auto self_destruct_call = BuildSelfDestructCall(context, member_id);
    if (self_destruct_call.has_value()) {
      DiscardExpr(context, self_destruct_call);
    }
  }
}

// Returns the body for `SubobjectDestroy.Op`.
static auto MakeSubobjectDestroyOpBody(Context& context, SemIR::LocId loc_id,
                                       SemIR::InstId callee_self_param_id,
                                       SemIR::TypeId self_type_id) -> void {
  while (self_type_id.has_value()) {
    auto inst = context.types().GetAsInst(self_type_id);
    CARBON_KIND_SWITCH(inst) {
      case SemIR::ArrayType::Kind: {
        return;
      }
      case CARBON_KIND(SemIR::ClassType class_type): {
        const auto& class_info = context.classes().Get(class_type.class_id);
        if (class_info.is_choice) {
          // A choice's repr fields (`ChoiceDiscriminant`, `ChoicePayload`) are
          // not scope members, so the field walk below cannot name them;
          // payload destructors do not run, as a placeholder. TODO:
          // choice-payload destroy synthesis.
          return;
        }
        // An adapter is destroyed as its adapted type, by that type's
        // `SelfDestruct` on `self` converted to it.
        if (auto adapted_type_id = class_info.GetAdaptedType(
                context.sem_ir(), class_type.specific_id);
            adapted_type_id.has_value()) {
          // `Core.Array` and `Core.MaybeUnformed` adapt a builtin type that has
          // nothing to destroy here: the `Core.Destroy` impl of an array
          // destroys its elements.
          if (context.types()
                  .IsOneOf<SemIR::ArrayType, SemIR::MaybeUnformedType>(
                      adapted_type_id)) {
            return;
          }
          auto adapted_id = AddInst<SemIR::AsCompatible>(
              context, loc_id,
              {.type_id = adapted_type_id, .source_id = callee_self_param_id});
          auto self_destruct_call = BuildSelfDestructCall(context, adapted_id);
          if (self_destruct_call.has_value()) {
            DiscardExpr(context, self_destruct_call);
          }
          return;
        }
        auto access_context =
            llvm::SaveAndRestore(context.access_context(),
                                 SemIR::NameScopeId::AllowHighestAccessLevel);

        DestroyStructFields(
            context, loc_id, callee_self_param_id,
            class_info
                .GetStructTypeFields(context.sem_ir(), class_type.specific_id)
                .drop_while([](SemIR::StructTypeField struct_field) {
                  // The vptr and a choice's discriminant aren't named members,
                  // and are trivially destructible.
                  return struct_field.name_id == SemIR::NameId::Vptr ||
                         struct_field.name_id ==
                             SemIR::NameId::ChoiceDiscriminant;
                }),
            GetAbstractBaseType(context, class_info, class_type.specific_id));
        return;
      }
      case CARBON_KIND(SemIR::ConstType const_type): {
        self_type_id =
            context.types().GetTypeIdForTypeInstId(const_type.inner_id);
        break;
      }
      case CARBON_KIND(SemIR::CustomLayoutType custom_layout_type): {
        // A native custom-layout type is a choice payload region or a union
        // representation. A union's fields are trivially destructible
        // (docs/design/unions.md, "Field rules in 0.1"); a choice payload's
        // types pass the payload allowlist (`IsInSliceChoicePayloadType`).
        // Nothing runs for either, as a placeholder. TODO: choice-payload
        // destroy synthesis.
        (void)custom_layout_type;
        return;
      }
      case SemIR::MaybeUnformedType::Kind: {
        // Only the owner of a `Core.MaybeUnformed(T)` knows whether it holds a
        // value, as `Core.Optional(T)` does, so its owner destroys that value.
        return;
      }
      case CARBON_KIND(SemIR::PartialType partial_type): {
        self_type_id =
            context.types().GetTypeIdForTypeInstId(partial_type.inner_id);
        break;
      }
      case CARBON_KIND(SemIR::StructType struct_type): {
        DestroyStructFields(
            context, loc_id, callee_self_param_id,
            context.struct_type_fields().Get(struct_type.fields_id));
        return;
      }
      case CARBON_KIND(SemIR::TupleType tuple_type): {
        auto tuple_elements =
            context.inst_blocks().Get(tuple_type.type_elements_id);
        CARBON_CHECK(!tuple_elements.empty(),
                     "empty tuples should be trivially destructible");

        for (auto i = static_cast<std::int64_t>(tuple_elements.size()) - 1;
             i >= 0; --i) {
          auto int_id = context.ints().Add(i);
          BuildSelfDestructCall(
              context,
              PerformTupleAccess(
                  context, loc_id, callee_self_param_id,
                  AddInst(context, loc_id,
                          SemIR::IntValue{
                              .type_id = GetSingletonType(
                                  context, SemIR::IntLiteralType::TypeInstId),
                              .int_id = int_id})));
        }
        return;
      }
      default: {
        CARBON_FATAL("Unexpected type for MakeSubobjectDestroyOpBody: {0}",
                     inst);
      }
    }
  }
}

static auto MakeSubobjectDestroyOpFunction(
    Context& context, SemIR::LocId loc_id, SemIR::TypeId self_type_id,
    SemIR::InterfaceId interface_id, DestroyFormat format) -> SemIR::InstId {
  auto name_id = context.core_identifiers().AddNameId(CoreIdentifier::Op);
  const auto& interface = context.interfaces().Get(interface_id);
  auto specific_interface = MakeCoreSpecificInterface(
      context, loc_id, interface_id, interface.generic_id, {});
  auto canonical_key = MakeGeneratedFunctionKey(context, specific_interface,
                                                self_type_id, name_id);

  auto [decl_id, function_id] = TryGetGeneratedFunction(context, canonical_key);
  if (!decl_id.has_value()) {
    std::tie(decl_id, function_id) = MakeGeneratedFunctionDecl(
        context, loc_id,
        {.parent_scope_id = interface.scope_with_self_id,
         .name_id = name_id,
         .self_type_id = self_type_id,
         .self_kind = ParamPatternKind::Ref});

    auto& function = context.functions().Get(function_id);

    auto builtin_kind = SemIR::BuiltinFunctionKind::None;
    switch (format) {
      case DestroyFormat::Trivial:
        builtin_kind = SemIR::BuiltinFunctionKind::NoOp;
        break;
      case DestroyFormat::NonTrivial: {
        // TODO: should we make a NameRef for `self`?
        auto call_params = context.inst_blocks().Get(function.call_params_id);
        CARBON_CHECK(
            call_params.size() == 1,
            "`Core.SubobjectDestroy.Op` should only have `ref self` as its "
            "parameter");
        context.inst_block_stack().Push();
        StartFunctionDefinition(context, decl_id, function_id);
        MakeSubobjectDestroyOpBody(context, loc_id, call_params[0],
                                   self_type_id);
        BuildReturnWithNoExpr(context, loc_id);
        FinishFunctionDefinition(context, function_id);
        context.inst_block_stack().Pop();
        break;
      }
      case DestroyFormat::NoDestroy:
        CARBON_FATAL("unexpected DestroyFormat::NoDestroy");
    }

    function.SetGenerated(context.generated_functions().Add(
        {.canonical_key = canonical_key,
         .function_id = function_id,
         .decl_id = decl_id,
         .builtin_function_kind = builtin_kind}));
  }
  return decl_id;
}

static auto MakeCustomWitnessConstantInst(
    Context& context, SemIR::LocId loc_id,
    SemIR::SpecificInterface query_specific_interface,
    SemIR::InstBlockId associated_entities_block_id) -> SemIR::InstId {
  // The witness is a CustomWitness of the query interface with a table that
  // contains each associated entity.
  auto const_id = EvalOrAddInst<SemIR::CustomWitness>(
      context, loc_id,
      {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
       .elements_id = associated_entities_block_id,
       .query_specific_interface_id =
           context.specific_interfaces().Add(query_specific_interface)});
  return context.constant_values().GetInstId(const_id);
}

struct TypesForSelfFacet {
  // A FacetType that contains only the query interface.
  SemIR::TypeId facet_type_for_query_specific_interface;
  // The query self as a type, which involves a conversion if it was a facet.
  SemIR::TypeId query_self_as_type_id;
};

static auto GetTypesForSelfFacet(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> TypesForSelfFacet {
  // The Self facet will have type FacetType, for the query interface.
  auto facet_type_for_query_specific_interface =
      context.types().GetTypeIdForTypeConstantId(
          GetFacetTypeForQuerySpecificInterface(context, loc_id,
                                                query_specific_interface));
  // The Self facet needs to point to a type value. If it's not one already,
  // convert to type.
  auto query_self_as_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  return {facet_type_for_query_specific_interface, query_self_as_type_id};
}

// Build a new facet from the query self, using a CustomWitness for the query
// interface with an entry for each associated entity so far.
static auto MakeSelfFacetWithCustomWitness(
    Context& context, SemIR::LocId loc_id, TypesForSelfFacet query_types,
    SemIR::SpecificInterface query_specific_interface,
    SemIR::InstBlockId associated_entities_block_id) -> SemIR::ConstantId {
  // We are building a facet value for a single interface, so the witness block
  // is a single witness for that interface.
  auto witnesses_block_id = context.inst_blocks().Add(
      {MakeCustomWitnessConstantInst(context, loc_id, query_specific_interface,
                                     associated_entities_block_id)});

  return EvalOrAddInst<SemIR::FacetValue>(
      context, loc_id,
      {.type_id = query_types.facet_type_for_query_specific_interface,
       .type_inst_id =
           context.types().GetTypeInstId(query_types.query_self_as_type_id),
       .witnesses_block_id = witnesses_block_id});
}

auto BuildCustomWitness(Context& context, SemIR::LocId loc_id,
                        SemIR::ConstantId query_self_const_id,
                        SemIR::SpecificInterface query_specific_interface,
                        llvm::ArrayRef<SemIR::InstId> values) -> SemIR::InstId {
  const auto& interface =
      context.interfaces().Get(query_specific_interface.interface_id);
  auto assoc_entities =
      context.inst_blocks().GetOrEmpty(interface.associated_entities_id);
  if (assoc_entities.size() != values.size()) {
    context.TODO(loc_id, ("Unsupported definition of interface " +
                          context.names().GetFormatted(interface.name_id))
                             .str());
    return SemIR::ErrorInst::InstId;
  }

  auto query_types_for_self_facet = GetTypesForSelfFacet(
      context, loc_id, query_self_const_id, query_specific_interface);

  // The values that will go in the witness table.
  llvm::SmallVector<SemIR::InstId> entries;

  auto interface_with_self_specific_id = SemIR::SpecificId::None;

  enum class AssociatedEntityState {
    None,
    AssociatedConstant,
    AssociatedFunction
  };
  auto associated_entity_state = AssociatedEntityState::None;
  // Build a witness with the current contents of the witness table. Each
  // specific interface has at most two witness tables: an optional table
  // for associated constants and a table for associated functions.
  //
  // We need to separate associated constants and associated functions since
  // associated entities can't depend on other entities in their own witness
  // table. To ensure that we don't end up with n^2 witness tables, and so
  // that we don't need to loop over the associated entities more than once,
  // we require that interfaces with a custom witness specify all of their
  // associated constants before their associated functions. Interfaces with
  // custom witness tables are hardcoded in the compiler, so this
  // restriction doesn't impact whether or not a type is definable.
  auto update_interface_with_self_specific_id =
      [&](SemIR::InstId assoc_entity_id) {
        auto decl_id =
            context.constant_values().GetConstantInstId(assoc_entity_id);
        CARBON_CHECK(decl_id.has_value(), "Non-constant associated entity");
        auto decl = context.insts().Get(decl_id);
        auto new_associated_entity_state =
            decl.kind() == SemIR::AssociatedConstantDecl::Kind
                ? AssociatedEntityState::AssociatedConstant
                : AssociatedEntityState::AssociatedFunction;
        CARBON_CHECK(new_associated_entity_state >= associated_entity_state,
                     "Implementation restriction: associated constants must be "
                     "defined before associated functions");
        if (associated_entity_state < new_associated_entity_state) {
          auto self_facet = MakeSelfFacetWithCustomWitness(
              context, loc_id, query_types_for_self_facet,
              query_specific_interface, context.inst_blocks().Add(entries));
          interface_with_self_specific_id = MakeSpecificWithInnerSelf(
              context, loc_id, interface.generic_id,
              interface.generic_with_self_id,
              query_specific_interface.specific_id, self_facet);
          associated_entity_state = new_associated_entity_state;
        }
      };

  // Fill in the witness table.
  for (const auto& [assoc_entity_id, value_id] :
       llvm::zip_equal(assoc_entities, values)) {
    LoadImportRef(context, assoc_entity_id);
    update_interface_with_self_specific_id(assoc_entity_id);
    CARBON_CHECK(
        !context.specifics().HasError(interface_with_self_specific_id));
    auto decl_id =
        context.constant_values().GetInstId(SemIR::GetConstantValueInSpecific(
            context.sem_ir(), interface_with_self_specific_id,
            assoc_entity_id));
    CARBON_CHECK(decl_id.has_value(), "Non-constant associated entity");
    auto decl = context.insts().Get(decl_id);
    CARBON_KIND_SWITCH(decl) {
      case CARBON_KIND(SemIR::StructValue struct_value): {
        if (struct_value.type_id == SemIR::ErrorInst::TypeId) {
          return SemIR::ErrorInst::InstId;
        }
        // TODO: If a thunk is needed, this will build a different value each
        // time it's called, so we won't properly deduplicate repeated
        // witnesses.
        entries.push_back(CheckAssociatedFunctionImplementation(
            context,
            context.types().GetAs<SemIR::FunctionType>(struct_value.type_id),
            query_specific_interface.specific_id, value_id,
            /*defer_thunk_definition=*/false));
        break;
      }
      case CARBON_KIND(SemIR::AssociatedConstantDecl decl): {
        if (decl.type_id == SemIR::ErrorInst::TypeId) {
          return SemIR::ErrorInst::InstId;
        }

        // TODO: remove once we have a test-case for all associated constants.
        // Special-case the ones we want to support in this if-statement, until
        // we're able to account for everything.
        if (decl.type_id != SemIR::TypeType::TypeId) {
          context.TODO(loc_id,
                       "Associated constant of type other than `TypeType` in "
                       "synthesized impl");
          return SemIR::ErrorInst::InstId;
        }

        auto type_id = context.insts().Get(value_id).type_id();
        CARBON_CHECK(type_id == SemIR::TypeType::TypeId ||
                     type_id == SemIR::ErrorInst::TypeId);
        auto impl_witness_associated_constant =
            AddInst<SemIR::ImplWitnessAssociatedConstant>(
                context, loc_id, {.type_id = type_id, .inst_id = value_id});
        entries.push_back(impl_witness_associated_constant);
        break;
      }
      default:
        CARBON_CHECK(decl_id == SemIR::ErrorInst::InstId,
                     "Unexpected kind of associated entity {0}", decl);
        return SemIR::ErrorInst::InstId;
    }
  }

  return MakeCustomWitnessConstantInst(context, loc_id,
                                       query_specific_interface,
                                       context.inst_blocks().Add(entries));
}

auto AsCoreIdentifier(SemIR::CoreInterface core_interface) -> CoreIdentifier {
  switch (core_interface) {
#define CARBON_SEM_IR_CORE_INTERFACE_EXCLUDE_UNKNOWN
#define CARBON_SEM_IR_CORE_INTERFACE_KIND(Name) \
  case SemIR::CoreInterface::Name:              \
    return CoreIdentifier::Name;
#include "toolchain/sem_ir/core_interface_kind.def"
    case SemIR::CoreInterface::Unknown:
      CARBON_FATAL("{0} doesn't have a `CoreIdentifier` mapping",
                   core_interface);
  }
}

auto GetCoreInterface(Context& context, SemIR::InterfaceId interface_id)
    -> SemIR::CoreInterface {
  const auto& interface = context.interfaces().Get(interface_id);
  if (!context.name_scopes().IsCorePackage(interface.parent_scope_id) ||
      !interface.name_id.AsIdentifierId().has_value()) {
    return SemIR::CoreInterface::Unknown;
  }

  return interface.core_interface;
}

auto BuildPrimitiveCopyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));

  auto op_id = MakeBuiltinOperatorFunction(
      context, loc_id, {self_type_id}, self_type_id, CoreIdentifier::Op,
      SemIR::BuiltinFunctionKind::PrimitiveCopy,
      query_specific_interface.interface_id);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {op_id});
}

// Returns the custom witness to use for copying a choice type or a native
// `union`, or nullopt for every other self so that classes, tuples, and
// primitives keep their existing behavior. See `LookupCustomWitness`. Mirrors
// `LookupSubobjectDestroyWitness` below.
//
// Unions (docs/design/unions.md, "Initialization and assignment"): because
// every field is trivially copyable, "every union is itself trivially
// copyable: copy initialization and assignment ... copy the union's full
// object representation — all `size(U)` bytes", the same per-field triviality
// argument as for choices. Only NATIVE unions take this witness: an imported
// C++ union keeps Clang's determination and copies through the C++ copy
// constructor (cpp/impl_lookup.cpp `BuildCopyWitness`), where a non-trivial
// member deletes it. As for choices, this witness shadows a user `impl as
// Core.Copy` written inside a union body (the custom-witness dispatch
// precedes candidate-impl iteration).
//
// Every definable choice's payload passes the payload check
// (`IsInSliceChoicePayloadType`, type.cpp): looked at through any adapters, it
// is an integer, float, bool or pointer type, the empty tuple, or `Optional` of
// a pointer. Anything else is rejected
// (check/testdata/choice/fail_todo_nontrivial_payload.carbon), and the same
// allowlist is enforced per specific at monomorphization, so a choice self is
// answered with a primitive-copy witness, the sanctioned C++-enum pattern
// (cpp/impl_lookup.cpp `BuildCopyWitness`: "it's an enum ... Perform a
// primitive copy"). The check queries no impl, so a `Core.Copy` impl that a
// payload adapter declares is not consulted. Classes stay fenced behind the
// `is_choice` predicate: upstream is undecided on class copyability
// (check/testdata/var/fail_not_copyable.carbon).
//
// Because the custom-witness dispatch precedes candidate-impl iteration at both
// call sites (impl_lookup.cpp: "Only consider candidates when a custom witness
// didn't apply"), this witness SHADOWS a user out-of-line
// `impl <choice> as Core.Copy` — the same posture `Destroy` already has for
// choices; pinned by check/testdata/choice/alternative_copy.carbon.
//
// The triviality argument — concrete and symbolic alike — is valid exactly
// while the payload check holds. When the check admits more payload types, or a
// payload adapter's own `Core.Copy` impl must be honored, this must become a
// real per-payload Copy walk, like destroy's field walk.
static auto LookupChoiceCopyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  auto class_type = context.insts().TryGetAs<SemIR::ClassType>(self_inst_id);
  if (!class_type) {
    return std::nullopt;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  bool is_native_union =
      class_info.is_union && class_info.scope_id.has_value() &&
      !context.name_scopes().Get(class_info.scope_id).is_cpp_scope();
  if (!class_info.is_choice && !is_native_union) {
    return std::nullopt;
  }

  if (!build_witness || query_self_const_id.is_symbolic()) {
    // The choice can be copied, but we shouldn't make a witness right now: a
    // symbolic self defers building to each concrete monomorphization — the
    // same posture as `LookupSubobjectDestroyWitness` and
    // `GetClassDestroyFormat`'s choice clause, justified by the same
    // per-specific payload rule.
    return SemIR::InstId::None;
  }

  // The generated `Op` is canonicalized per (interface, self) by
  // `MakeBuiltinOperatorFunction` (upstream #7729), so no mangling-hint scope
  // is passed any more.
  return BuildPrimitiveCopyWitness(context, loc_id, query_self_const_id,
                                   query_specific_interface);
}

// Makes the `Copy.Op` function for a struct type, whose body is
// `return self;`. Initializing the struct return from the `self` value copies
// each field through its own type's `Core.Copy` impl, in field order (the
// field-wise struct conversion in convert.cpp), so this function never copies
// the struct as a whole.
static auto MakeStructCopyOpFunction(Context& context, SemIR::LocId loc_id,
                                     SemIR::TypeId self_type_id,
                                     SemIR::InterfaceId interface_id)
    -> SemIR::InstId {
  auto name_id = context.core_identifiers().AddNameId(CoreIdentifier::Op);
  const auto& interface = context.interfaces().Get(interface_id);
  auto specific_interface = MakeCoreSpecificInterface(
      context, loc_id, interface_id, interface.generic_id, {});
  auto canonical_key = MakeGeneratedFunctionKey(context, specific_interface,
                                                self_type_id, name_id);
  auto [decl_id, function_id] = TryGetGeneratedFunction(context, canonical_key);
  if (decl_id.has_value()) {
    return decl_id;
  }

  std::tie(decl_id, function_id) = MakeGeneratedFunctionDecl(
      context, loc_id,
      {.parent_scope_id = interface.scope_with_self_id,
       .name_id = name_id,
       .self_type_id = self_type_id,
       .self_kind = ParamPatternKind::Value,
       .return_form = ReturnExprAsForm(
           context, loc_id, context.types().GetTypeInstId(self_type_id))});
  auto& function = context.functions().Get(function_id);
  // Register the function before building its body, so that a lookup of the
  // same witness while the body is built finds this declaration.
  function.SetGenerated(context.generated_functions().Add(
      {.canonical_key = canonical_key,
       .function_id = function_id,
       .decl_id = decl_id,
       .builtin_function_kind = SemIR::BuiltinFunctionKind::None}));

  CARBON_CHECK(function.call_param_ranges.implicit_size() +
                       function.call_param_ranges.explicit_size() ==
                   1,
               "`Core.Copy.Op` should only have `self` as its parameter");
  auto self_param_id =
      context.inst_blocks().Get(function.call_params_id).front();
  context.inst_block_stack().Push();
  StartFunctionDefinition(context, decl_id, function_id);
  BuildReturnWithExpr(context, loc_id, self_param_id);
  FinishFunctionDefinition(context, function_id);
  context.inst_block_stack().Pop();
  return decl_id;
}

// Returns the custom witness that a struct type implements `Core.Copy`, or
// nullopt for every other self. A struct type is copied field-wise, so it
// implements `Core.Copy` when the type of each of its fields does
// (docs/design/classes.md, "Operations performed field-wise"). See
// `LookupCustomWitness`. Unlike the choice witness, this one is a fallback (see
// `IsFallbackCustomWitness`): an `impl` that matches the struct type, such as a
// user's `impl {.c: C} as Core.Copy`, is used in its place.
static auto LookupStructCopyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  auto struct_type = context.insts().TryGetAs<SemIR::StructType>(self_inst_id);
  if (!struct_type) {
    return std::nullopt;
  }

  auto copy_facet_const_id =
      GetInterfaceType(context, query_specific_interface.interface_id,
                       query_specific_interface.specific_id)
          .AsConstantId();
  for (auto field : context.struct_type_fields().Get(struct_type->fields_id)) {
    auto field_type_const_id =
        context.constant_values().Get(field.type_inst_id);
    auto witnesses_id =
        LookupImplWitness(context, loc_id, field_type_const_id,
                          copy_facet_const_id, /*diagnose=*/false);
    if (!witnesses_id.has_value() || witnesses_id.has_error_value()) {
      return std::nullopt;
    }
  }

  if (!build_witness || query_self_const_id.is_symbolic()) {
    // The struct can be copied, but the witness is built later, for each
    // concrete struct type: the `LookupChoiceCopyWitness` posture.
    return SemIR::InstId::None;
  }

  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  auto op_id = MakeStructCopyOpFunction(context, loc_id, self_type_id,
                                        query_specific_interface.interface_id);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {op_id});
}

// Returns the custom witness that a native `union` implements
// `Core.UnformedInit`, or nullopt for every other self. See
// `LookupCustomWitness`. Mirrors `LookupChoiceCopyWitness` above.
//
// A union variable declared without an initializer is in the unformed state
// (docs/design/unions.md, "Initialization and assignment"): every union is
// trivially destructible and trivially copyable under the 0.1 field rules, so
// any in-memory representation satisfies the unformed-state requirements,
// exactly as for `i32`. `UnformedInit` declares no associated entities, so
// the witness table is empty; the prelude's blanket `impl forall [T:
// UnformedInit] T as DefaultOrUnformed` then makes `var u: U;` a
// `make_uninitialized` call. A synthesized `Default` witness would instead
// declare the variable formed, contradicting the design. Imported C++ unions
// are unaffected: they reach `DefaultOrUnformed` through `Default` (the C++
// default constructor, cpp/impl_lookup.cpp).
static auto LookupUnionUnformedInitWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  auto class_type = context.insts().TryGetAs<SemIR::ClassType>(self_inst_id);
  if (!class_type) {
    return std::nullopt;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  if (!class_info.is_union || !class_info.scope_id.has_value() ||
      context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
    return std::nullopt;
  }

  if (!build_witness || query_self_const_id.is_symbolic()) {
    // The union permits unformed initialization, but we shouldn't make a
    // witness right now; a symbolic self (unreachable for a 0.1 union, which
    // is never generic) would defer to each concrete monomorphization, the
    // `LookupChoiceCopyWitness` posture.
    return SemIR::InstId::None;
  }

  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, /*values=*/{});
}

// Builds a custom witness for the `SubobjectDestroy` interface.
//
// `op_id` refers to the synthesised `SubobjectDestroy.Op` and is generated
// differently based on whether the specific is a Carbon type or a C++ type.
static auto BuildSubobjectDestroyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, DestroyFormat format)
    -> SemIR::InstId {
  CARBON_CHECK(format != DestroyFormat::NoDestroy);

  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  auto op_id = MakeSubobjectDestroyOpFunction(
      context, loc_id, self_type_id, query_specific_interface.interface_id,
      format);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, op_id);
}

auto BuildTrivialSubobjectDestroyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  return BuildSubobjectDestroyWitness(context, loc_id, query_self_const_id,
                                      query_specific_interface,
                                      DestroyFormat::Trivial);
}

static auto LookupSubobjectDestroyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto format = GetDestroyFormat(context, loc_id, query_self_const_id);
  if (!format) {
    return SemIR::ErrorInst::InstId;
  }

  if (*format == DestroyFormat::NoDestroy) {
    return std::nullopt;
  }

  if (!build_witness || query_self_const_id.is_symbolic()) {
    return SemIR::InstId::None;
  }

  return BuildSubobjectDestroyWitness(context, loc_id, query_self_const_id,
                                      query_specific_interface, *format);
}

// Builds a custom witness for `Core.TrivialDestroy` and returns its `InstId` if
// `Self` has trivial destruction. Returns `InstId::None` if we should defer
// building the witness, and `std::nullopt` if the object doesn't have trivial
// destruction.
static auto MakeTrivialDestroyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  if (!build_witness || query_self_const_id.is_symbolic()) {
    return SemIR::InstId::None;
  }

  auto witness_prep =
      DestroyFormatWitnessContext::PrepareForLookup(context, loc_id);
  if (!witness_prep) {
    return std::nullopt;
  }

  auto destroy_format = witness_prep->GetDestroyFormatForOneType(
      context, loc_id,
      context.types().GetTypeInstIdForTypeConstantId(query_self_const_id));
  if (!destroy_format || *destroy_format != DestroyFormat::Trivial) {
    return std::nullopt;
  }

  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {});
}

// Requires `type_id`, the source or destination type of a built-in conversion,
// to be complete.
static auto RequireCompleteConversionType(Context& context, SemIR::LocId loc_id,
                                          SemIR::TypeId type_id, bool is_source)
    -> bool {
  return RequireCompleteType(context, type_id, loc_id, [&] {
    CARBON_DIAGNOSTIC(IncompleteTypeInBuiltinConversion, Error,
                      "built-in conversion {0:from|to} incomplete type {1}",
                      Diagnostics::BoolAsSelect, SemIR::TypeId);
    return context.emitter().Build(loc_id, IncompleteTypeInBuiltinConversion,
                                   is_source, type_id);
  });
}

static auto MakeIntFitsInWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto args_id = query_specific_interface.specific_id;
  if (!args_id.has_value()) {
    return std::nullopt;
  }
  auto args_block_id = context.specifics().Get(args_id).args_id;
  auto args_block = context.inst_blocks().Get(args_block_id);
  if (args_block.size() != 1) {
    return std::nullopt;
  }

  auto dest_const_id = context.constant_values().Get(args_block[0]);
  if (!dest_const_id.is_constant()) {
    return std::nullopt;
  }

  auto src_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  auto dest_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(dest_const_id));

  if (!RequireCompleteConversionType(context, loc_id, src_type_id,
                                     /*is_source=*/true) ||
      !RequireCompleteConversionType(context, loc_id, dest_type_id,
                                     /*is_source=*/false)) {
    return std::nullopt;
  }

  auto src_info = context.types().TryGetIntTypeInfo(src_type_id);
  if (!src_info) {
    return std::nullopt;
  }

  auto dest_info = context.types().TryGetIntTypeInfo(dest_type_id);
  if (!dest_info) {
    if (src_info->bit_width == IntId::None) {
      return std::nullopt;
    }
    // Check if the destination is a floating-point type.
    auto dest_object_rep_id = context.types().GetObjectRepr(dest_type_id);
    if (auto dest_float_type =
            context.types().TryGetAs<SemIR::FloatType>(dest_object_rep_id)) {
      const auto& src_width = context.ints().Get(src_info->bit_width);
      unsigned int float_precision = llvm::APFloat::semanticsPrecision(
          dest_float_type->float_kind.Semantics());
      // For iN we need one fewer bit. We don't need to worry about the value
      // -2^(N-1) needing all N bits, as it can always be represented exactly.
      if (src_width.sgt(src_info->is_signed ? float_precision + 1
                                            : float_precision)) {
        return std::nullopt;
      }
      if (!build_witness) {
        return SemIR::InstId::None;
      }
      return BuildCustomWitness(context, loc_id, query_self_const_id,
                                query_specific_interface, {});
    }
    return std::nullopt;
  }

  // If the bit width is unknown (e.g., due to symbolic evaluation), we cannot
  // determine whether it fits yet.
  if (src_info->bit_width == IntId::None ||
      dest_info->bit_width == IntId::None) {
    return std::nullopt;
  }

  const auto& src_width = context.ints().Get(src_info->bit_width);
  const auto& dest_width = context.ints().Get(dest_info->bit_width);

  bool fits = false;
  if (src_info->is_signed && !dest_info->is_signed) {
    // Signed -> unsigned: would truncate the sign bit.
    fits = false;
  } else if (src_info->is_signed == dest_info->is_signed) {
    // Signed -> signed or unsigned -> unsigned: allow widening or preserving
    // width.
    fits = src_width.sle(dest_width);
  } else {
    // Unsigned -> signed: strict widening required.
    fits = src_width.slt(dest_width);
  }

  if (!fits) {
    return std::nullopt;
  }

  if (!build_witness) {
    return SemIR::InstId::None;
  }

  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {});
}

static auto MakeFloatFitsInWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto args_id = query_specific_interface.specific_id;
  if (!args_id.has_value()) {
    return std::nullopt;
  }
  auto args_block_id = context.specifics().Get(args_id).args_id;
  auto args_block = context.inst_blocks().Get(args_block_id);
  if (args_block.size() != 1) {
    return std::nullopt;
  }

  auto dest_const_id = context.constant_values().Get(args_block[0]);
  if (!dest_const_id.is_constant()) {
    return std::nullopt;
  }

  auto src_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  auto dest_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(dest_const_id));

  if (!RequireCompleteConversionType(context, loc_id, src_type_id,
                                     /*is_source=*/true) ||
      !RequireCompleteConversionType(context, loc_id, dest_type_id,
                                     /*is_source=*/false)) {
    return std::nullopt;
  }

  // Ensure both are actually floating-point types.
  auto src_object_rep_id = context.types().GetObjectRepr(src_type_id);
  auto src_float_type =
      context.types().TryGetAs<SemIR::FloatType>(src_object_rep_id);
  if (!src_float_type) {
    return std::nullopt;
  }

  auto dest_object_rep_id = context.types().GetObjectRepr(dest_type_id);
  auto dest_float_type =
      context.types().TryGetAs<SemIR::FloatType>(dest_object_rep_id);
  if (!dest_float_type) {
    return std::nullopt;
  }

  // Get their bit widths.
  auto src_width_opt =
      context.sem_ir().GetZExtIntValue(src_float_type->bit_width_id);
  auto dest_width_opt =
      context.sem_ir().GetZExtIntValue(dest_float_type->bit_width_id);

  if (!src_width_opt || !dest_width_opt) {
    // If the bit width is unknown (e.g. symbolic), we can't decide yet.
    return std::nullopt;
  }

  const auto& src_semantics = src_float_type->float_kind.Semantics();
  const auto& dest_semantics = dest_float_type->float_kind.Semantics();
  if (!llvm::APFloat::isRepresentableBy(src_semantics, dest_semantics)) {
    return std::nullopt;
  }

  if (!build_witness) {
    return SemIR::InstId::None;
  }

  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {});
}

auto IsFallbackCustomWitness(Context& context,
                             SemIR::CoreInterface core_interface,
                             SemIR::ConstantId query_self_const_id) -> bool {
  if (core_interface != SemIR::CoreInterface::Copy) {
    return false;
  }
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  return context.insts().Is<SemIR::StructType>(self_inst_id);
}

auto LookupCustomWitness(Context& context, SemIR::LocId loc_id,
                         SemIR::CoreInterface core_interface,
                         SemIR::ConstantId query_self_const_id,
                         SemIR::SpecificInterface query_specific_interface,
                         bool build_witness) -> std::optional<SemIR::InstId> {
  switch (core_interface) {
    case SemIR::CoreInterface::Copy:
      // Choice types and native unions take a synthesized primitive-copy
      // witness, and struct types a field-wise one; every other self answers
      // nullopt, leaving the TODO below in place for upstream's own
      // copy/move/conversion work.
      if (auto witness = LookupChoiceCopyWitness(
              context, loc_id, query_self_const_id, query_specific_interface,
              build_witness)) {
        return witness;
      }
      return LookupStructCopyWitness(context, loc_id, query_self_const_id,
                                     query_specific_interface, build_witness);
    case SemIR::CoreInterface::UnformedInit:
      // Native unions implement `UnformedInit` through an empty custom witness;
      // every other self answers nullopt, so the prelude's own `UnformedInit`
      // impls keep their existing behavior.
      return LookupUnionUnformedInitWitness(
          context, loc_id, query_self_const_id, query_specific_interface,
          build_witness);
    case SemIR::CoreInterface::FloatFitsIn:
      return MakeFloatFitsInWitness(context, loc_id, query_self_const_id,
                                    query_specific_interface, build_witness);
    case SemIR::CoreInterface::IntFitsIn:
      return MakeIntFitsInWitness(context, loc_id, query_self_const_id,
                                  query_specific_interface, build_witness);
    case SemIR::CoreInterface::SubobjectDestroy:
      return LookupSubobjectDestroyWitness(context, loc_id, query_self_const_id,
                                           query_specific_interface,
                                           build_witness);
    case SemIR::CoreInterface::TrivialDestroyImpl:
      return MakeTrivialDestroyWitness(context, loc_id, query_self_const_id,
                                       query_specific_interface, build_witness);
    case SemIR::CoreInterface::AddAssignWith:
    case SemIR::CoreInterface::AddWith:
    case SemIR::CoreInterface::AssignWith:
    case SemIR::CoreInterface::CppContiguousRange:
    case SemIR::CoreInterface::CppRangeForIterate:
    case SemIR::CoreInterface::CppUnsafeDeref:
    case SemIR::CoreInterface::Dec:
    case SemIR::CoreInterface::Default:
    case SemIR::CoreInterface::DivAssignWith:
    case SemIR::CoreInterface::DivWith:
    case SemIR::CoreInterface::EqWith:
    case SemIR::CoreInterface::Inc:
    case SemIR::CoreInterface::ModAssignWith:
    case SemIR::CoreInterface::ModWith:
    case SemIR::CoreInterface::MulAssignWith:
    case SemIR::CoreInterface::MulWith:
    case SemIR::CoreInterface::Negate:
    case SemIR::CoreInterface::OrderedWith:
    case SemIR::CoreInterface::SubAssignWith:
    case SemIR::CoreInterface::SubWith:
    case SemIR::CoreInterface::Swap:
    case SemIR::CoreInterface::Unknown:
      // TODO: Handle more interfaces, particularly copy, move, and conversion.
      return std::nullopt;
  }
}

}  // namespace Carbon::Check
