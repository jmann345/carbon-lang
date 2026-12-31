// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/custom_witness.h"

#include <array>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Decl.h"
#include "common/set.h"
#include "llvm/ADT/APFloat.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/Support/SaveAndRestore.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/call.h"
#include "toolchain/check/class.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/impl_lookup.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/function.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/literal.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/pending_block.h"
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

    auto is_no_op = IsDestroyOpNoOp(context, loc_id, type_inst_id);
    if (!is_no_op) {
      return std::nullopt;
    }
    return *is_no_op ? DestroyFormat::Trivial : DestroyFormat::NonTrivial;
  }

  // Returns whether `Core.Destroy.Op` is a no-op for the type, which has to
  // implement `Core.SubobjectDestroy`. This doesn't tell whether the subobjects
  // need destruction. Returns `std::nullopt` if a toolchain error occurs.
  auto IsDestroyOpNoOp(Context& context, SemIR::LocId loc_id,
                       SemIR::TypeInstId type_inst_id) -> std::optional<bool> {
    const auto op_name_id =
        context.core_identifiers().AddNameId(CoreIdentifier::Op);
    auto destroy_op_fn_id = GetAssociatedFunction(
        context, loc_id, type_inst_id, destroy_interface_, op_name_id);
    if (destroy_op_fn_id == std::nullopt) {
      // The toolchain diagnoses a missing `Core.Destroy` elsewhere.
      return std::nullopt;
    }

    if (*destroy_op_fn_id == SemIR::FunctionId::None) {
      // A cycle or termination error in the lookup was already diagnosed.
      if (!context.impl_lookup_stack().empty() &&
          context.impl_lookup_stack().back().diagnosed_cycle) {
        return std::nullopt;
      }
      CARBON_DIAGNOSTIC(MissingImplForCoreDestroyOp, Error,
                        "{0} declares a custom implementation for "
                        "`Core.Destroy`, but doesn't define `Core.Destroy.Op`",
                        InstIdAsType);
      context.emitter().Emit(loc_id, MissingImplForCoreDestroyOp, type_inst_id);
      return std::nullopt;
    }
    const auto& destroy_op_fn = context.functions().Get(*destroy_op_fn_id);
    return destroy_op_fn.GetBuiltinFunctionKind(context.sem_ir()) ==
           SemIR::BuiltinFunctionKind::NoOp;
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

// Determines the destroy format for a struct or the fields of a class.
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
    DestroyFormatWitnessContext& witness_context,
    SemIR::TypeId abstract_base_type_id = SemIR::TypeId::None)
    -> std::optional<DestroyFormat> {
  auto result = DestroyFormat::Trivial;
  for (const auto& subobject : fields) {
    auto type_inst_id = subobject.type_inst_id;
    // An abstract base is destroyed as `partial`; see `DestroyStructFields`.
    if (abstract_base_type_id.has_value() &&
        subobject.name_id == SemIR::NameId::Base) {
      type_inst_id = context.types().GetTypeInstId(GetQualifiedType(
          context, abstract_base_type_id, SemIR::TypeQualifiers::Partial));
    }
    auto destroy_format = witness_context.GetDestroyFormatForOneType(
        context, loc_id, type_inst_id);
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

// Choices and adapters are handled separately. A vptr, when present,
// precedes the base and declared fields and has no destructor.
static auto ClassFieldsForDestruction(
    llvm::ArrayRef<SemIR::StructTypeField> fields)
    -> llvm::ArrayRef<SemIR::StructTypeField> {
  if (!fields.empty() && fields.front().name_id == SemIR::NameId::Vptr) {
    return fields.drop_front();
  }
  return fields;
}

// Concrete operations inspect every part. For a symbolic choice we can
// already ask about destruction of parts with a checked copy. The remaining
// parts have their operations checked at completion.
enum class ChoiceParts { All, Checked, Unchecked };

// Inspect the declared parameters. The compiler-generated tuple that holds
// them has no copy or destruction operation of its own. If a representation
// is unavailable, the caller cannot assume the missing parts are trivial.
static auto AppendChoiceParts(Context& context, SemIR::ClassType class_type,
                              ChoiceParts selection,
                              llvm::SmallVectorImpl<SemIR::TypeId>& type_ids)
    -> bool {
  auto type_id =
      GetClassType(context, class_type.class_id, class_type.specific_id);
  for (const auto& alternative :
       context.classes().Get(class_type.class_id).choice_alternatives) {
    if (alternative.payload_field_index < 0 ||
        (selection == ChoiceParts::Checked &&
         alternative.unchecked_parts.all()) ||
        (selection == ChoiceParts::Unchecked &&
         alternative.unchecked_parts.none())) {
      continue;
    }
    auto info =
        GetChoicePayloadInfo(context, type_id, alternative.payload_field_index);
    if (!info) {
      return false;
    }
    auto tuple =
        context.types().GetAs<SemIR::TupleType>(info->payload_tuple_type_id);
    auto parts = context.inst_blocks().Get(tuple.type_elements_id);
    CARBON_CHECK(parts.size() == alternative.unchecked_parts.size());
    for (auto [i, part_id] : llvm::enumerate(parts)) {
      auto kind = alternative.unchecked_parts[i] ? ChoiceParts::Unchecked
                                                 : ChoiceParts::Checked;
      if (selection == ChoiceParts::All || selection == kind) {
        type_ids.push_back(context.types().GetTypeIdForTypeInstId(part_id));
      }
    }
  }
  return true;
}

// Determines the destroy format for a class type.
//
// Returns:
//   -   `std::nullopt`, if a toolchain error occurs (e.g. failed to look up
//       `Core.SubobjectDestroy`);
//   -   Otherwise, `DestroyFormat::NoDestroy`, in the following cases:
//       -   The class is abstract and non-partial; or
//       -   the class is a C++ type and non-partial; or
//       -   any of the class's subobjects cannot be destroyed;
//   -   Otherwise, the destroy format of the class itself, if it is a C++ type;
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

  // `LookupCppImpl` handles C++ types, but not qualified ones. A `partial` C++
  // object is destroyed as one of the class itself.
  if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
    if (!is_partial) {
      return DestroyFormat::NoDestroy;
    }
    return witness_context.GetDestroyFormatForOneType(
        context, loc_id,
        context.types().GetTypeInstId(GetClassType(context, class_type.class_id,
                                                   class_type.specific_id)));
  }

  if (class_info.is_choice) {
    // The payload parameters are subobjects. Their storage tuple has no
    // destructor of its own. A symbolic query checks only the parts with a
    // checked copy and cannot establish triviality.
    auto selection =
        query_is_symbolic ? ChoiceParts::Checked : ChoiceParts::All;
    llvm::SmallVector<SemIR::TypeId> parts;
    if (!AppendChoiceParts(context, class_type, selection, parts)) {
      return DestroyFormat::NoDestroy;
    }
    auto result = DestroyFormat::Trivial;
    for (auto part : parts) {
      auto format = witness_context.GetDestroyFormatForOneType(
          context, loc_id, context.types().GetTypeInstId(part));
      if (!format || *format == DestroyFormat::NoDestroy) {
        return format;
      }
      result = std::max(result, *format);
    }
    return query_is_symbolic ? DestroyFormat::NonTrivial : result;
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

  // The storage struct has no operation of its own. Check the fields
  // that DestroyStructFields will actually destroy, including the base.
  if (auto repr = context.types().TryGetAs<SemIR::StructType>(object_repr_id)) {
    return GetStructDestroyFormat(
        context, loc_id,
        ClassFieldsForDestruction(
            context.struct_type_fields().Get(repr->fields_id)),
        witness_context,
        GetAbstractBaseType(context, class_info, class_type.specific_id));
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
      if (auto class_type = context.insts().TryGetAs<SemIR::ClassType>(
              partial_type.inner_id)) {
        return GetClassDestroyFormat(
            context, loc_id, *class_type,
            context.types().GetCompleteTypeInfo(type_id), *witness_prep,
            /*is_partial=*/true, query_self_const_id.is_symbolic());
      }
      // The inner type is a type parameter, or any type that a specific gives
      // it. A type that `partial` can't be applied to is still used after the
      // error.
      return witness_prep->GetDestroyFormatForOneType(context, loc_id,
                                                      partial_type.inner_id);
    }
    case CARBON_KIND(SemIR::StructType struct_type): {
      return GetStructDestroyFormat(
          context, loc_id,
          context.struct_type_fields().Get(struct_type.fields_id),
          *witness_prep);
    }
    case CARBON_KIND(SemIR::CustomLayoutType custom_layout_type): {
      // A native custom-layout type is the payload region of a choice, whose
      // fields are the payloads of its alternatives, or the object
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

// Returns true if the given impl of `sem_ir` is declared in package `Core`. Any
// file can hold impls of the prelude, as imports.
static auto IsDeclaredInCore(const SemIR::File& sem_ir, const SemIR::Impl& impl)
    -> bool {
  return SemIR::GetCanonicalFileAndInstId(&sem_ir, impl.first_decl_id())
             .first->package_id() == PackageNameId::Core;
}

// Checks whether the program declares a Copy impl for any specific of
// this class. Callers that only need the current answer can skip lookup
// when the program has no such impl. A union field also depends on the
// absence of a later copy and therefore needs the specific lookup.
//
// Check imported impls in their declaring files without materializing them
// in the local store.
static auto HasUserCopyImplForClass(Context& context,
                                    SemIR::ClassType class_type) -> bool {
  const auto& class_info = context.classes().Get(class_type.class_id);

  // The local store: impls declared in this file.
  if (context.sem_ir().package_id() != PackageNameId::Core) {
    for (auto [_, impl] : context.impls().enumerate()) {
      if (!impl.interface.interface_id.has_value() ||
          GetCoreInterface(context, impl.interface.interface_id) !=
              SemIR::CoreInterface::Copy) {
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
                                 SemIR::CoreInterface::Copy)) {
        continue;
      }
      if (IsDeclaredInCore(import_sem_ir, impl)) {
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

// Whether a lookup for a single interface selected a user-provided impl.
static auto IsUserImplWitness(Context& context,
                              SemIR::InstBlockIdOrError witnesses_id) -> bool {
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

// Returns whether an object of the class is copied by an `impl` of `Core.Copy`
// that is declared outside of package `Core`.
static auto IsCopiedByUserImpl(Context& context, SemIR::LocId loc_id,
                               SemIR::ClassType class_type) -> bool {
  // Most classes have no such impl, and need no lookup.
  if (!HasUserCopyImplForClass(context, class_type)) {
    return false;
  }

  auto type_id =
      GetClassType(context, class_type.class_id, class_type.specific_id);
  auto witnesses =
      LookupCoreImplWitness(context, loc_id, CoreIdentifier::Copy, type_id);
  return IsUserImplWitness(context, witnesses);
}

// The absence of an impl can itself be a requirement. Recheck the first
// such query for this concrete type and interface at the end of the file.
static auto RecordMissingImpl(Context& context, SemIR::LocId loc_id,
                              SemIR::TypeId type_id,
                              SemIR::InterfaceId interface_id,
                              bool ignore_core_impl) -> void {
  SemIR::LookupImplWitness query = {
      .type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
      .query_self_inst_id = context.types().GetTypeInstId(type_id),
      .query_specific_interface_id = context.specific_interfaces().Add(
          {.interface_id = interface_id,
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
                        .witness_id = SemIR::ConstantId::None,
                        .ignore_core_impl = ignore_core_impl});
  }
}

auto HasNonTrivialUserCopyImpl(Context& context, SemIR::LocId loc_id,
                               SemIR::TypeId type_id) -> bool {
  auto copy_id = SemIR::InterfaceId::None;
  llvm::SmallVector<SemIR::TypeId> missing;
  // Iterative worklist, mirroring `IsTriviallyDestructible`'s walk through
  // arrays, adapters, object representations and aggregates; a class found
  // anywhere in the shape is checked for a user `Core.Copy` impl.
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto current_id = worklist.pop_back_val();
    // The array class has its own operations. A known zero bound leaves
    // no elements in its representation to check.
    if (auto array = context.types().TryGetAs<SemIR::ArrayType>(current_id);
        array && context.sem_ir().GetZExtIntValue(array->bound_id) == 0) {
      continue;
    }
    if (AddPartsOfAggregate(context, current_id, worklist)) {
      continue;
    }
    auto class_type = context.types().TryGetAs<SemIR::ClassType>(current_id);
    if (!class_type) {
      // Scalars, pointers and everything else contain no class.
      continue;
    }
    if (!copy_id.has_value()) {
      if (!TryLookupNameInCore(context, loc_id, CoreIdentifier::Copy)
               .has_value()) {
        return false;
      }
      copy_id = GetCoreInterfaceId(context, loc_id, CoreIdentifier::Copy);
      if (!copy_id.has_value()) {
        return false;
      }
    }

    // Even if no impl for the class has been seen yet, this field depends
    // on the result for this specific. A later declaration can change it.
    auto self = context.types().GetConstantId(current_id);
    auto witnesses = LookupImplWitness(
        context, loc_id, self,
        GetInterfaceType(context, copy_id, SemIR::SpecificId::None)
            .AsConstantId(),
        /*diagnose=*/false);
    if (!witnesses.has_value() && self.is_concrete()) {
      missing.push_back(current_id);
    }
    if (IsUserImplWitness(context, witnesses)) {
      return true;
    }
    auto object_repr_id = GetAdaptedTypeOrObjectRepr(context, *class_type);
    if (!object_repr_id.has_value() || !object_repr_id.is_concrete()) {
      // Not a shape this walk knows; the destructible half rejects it.
      continue;
    }
    worklist.push_back(object_repr_id);
  }
  // A field already rejected above does not depend on a failed lookup.
  for (auto id : missing) {
    RecordMissingImpl(context, loc_id, id, copy_id, /*ignore_core_impl=*/true);
  }
  return false;
}

// What impl lookup finds for `Base as Core.DestroyImpl`.
enum class BaseDestroyImpl : uint8_t {
  // An impl declared outside `Core`: the base class's own.
  Own,
  // An impl in `Core`, or the toolchain's default `no_op` witness.
  Core,
  // No impl. An abstract class doesn't get the default, which requires
  // `Core.SubobjectDestroy`.
  None,
};

static auto LookupBaseDestroyImpl(Context& context, SemIR::LocId loc_id,
                                  SemIR::InterfaceId destroy_impl_id,
                                  SemIR::TypeId base_type_id)
    -> BaseDestroyImpl {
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
// own for this specific: an impl that impl lookup finds for it, which isn't in
// `Core` or the toolchain's default. When a concrete query finds no impl at
// all, as for an abstract class without one, the query is also poisoned as one
// that found no impl, so that an `impl` declared later in the file that would
// be found is diagnosed at the end of the file
// (docs/design/generics/details.md, "Declaring implementations": an `impl` that
// matches a query must be declared before the query). A query that finds the
// toolchain's default was poisoned by the lookup that found it, as a fallback
// result, or by the lookup of the base's destroy format.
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
    RecordMissingImpl(context, loc_id, base_type_id, destroy_impl_id,
                      /*ignore_core_impl=*/false);
  }
  return found == BaseDestroyImpl::Own;
}

auto HasTrivialClassShapeForExport(const SemIR::Class& class_info) -> bool {
  return !class_info.base_id.has_value() &&
         !class_info.vtable_decl_id.has_value() && !class_info.is_dynamic &&
         class_info.inheritance_kind != SemIR::Class::InheritanceKind::Abstract;
}

// Returns true if no `impl` makes the destruction of the given concrete type do
// anything. Impl lookup gives the same answer in every file, and makes an
// `impl` that follows and changes the answer an error.
static auto HasNoDestroyImplWithWork(Context& context, SemIR::LocId loc_id,
                                     SemIR::TypeId type_id) -> bool {
  if (!TryLookupNameInCore(context, loc_id, CoreIdentifier::TrivialDestroyImpl)
           .has_value()) {
    // Without the interfaces of the prelude, there is no such `impl`.
    return true;
  }
  context.inst_block_stack().Push();
  auto is_trivial = HasTrivialDestruction(context, loc_id, type_id);
  context.inst_block_stack().PopAndDiscard();
  return is_trivial.value_or(false);
}

auto IsTriviallyDestructible(Context& context, SemIR::LocId loc_id,
                             SemIR::TypeId type_id) -> bool {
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
        // Walk into the adapted type or the object representation — the
        // same dispatch `GetClassDestroyFormat` uses for its member walk.
        auto object_repr_id = GetAdaptedTypeOrObjectRepr(context, class_type);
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
  return HasNoDestroyImplWithWork(context, loc_id, type_id);
}

// Returns whether an `impl` of `Core.DestroyImpl` does something when an object
// of the class is destroyed, apart from destroying its parts.
static auto IsDestroyedByImpl(Context& context, SemIR::LocId loc_id,
                              SemIR::ClassType class_type) -> bool {
  if (!TryLookupNameInCore(context, loc_id, CoreIdentifier::DestroyImpl)
           .has_value()) {
    return false;
  }
  auto type_id =
      GetClassType(context, class_type.class_id, class_type.specific_id);
  if (context.classes().Get(class_type.class_id).inheritance_kind ==
      SemIR::Class::InheritanceKind::Abstract) {
    // An abstract base has no destroy format as a complete object. Its
    // subobjects are already in the walk, so only its own impl matters.
    return BaseHasOwnDestroyImpl(context, loc_id, type_id);
  }
  auto witness_context =
      DestroyFormatWitnessContext::PrepareForLookup(context, loc_id);
  if (!witness_context) {
    return true;
  }
  auto type_inst_id = context.types().GetTypeInstId(type_id);
  auto format = witness_context->GetDestroyFormatForOneType(context, loc_id,
                                                            type_inst_id);
  if (format == DestroyFormat::Trivial) {
    return false;
  }
  // This is not trivial if there is a C++ class in the object either.
  return format != DestroyFormat::NonTrivial ||
         witness_context->IsDestroyOpNoOp(context, loc_id, type_inst_id) !=
             true;
}

// Returns whether `self_const_id` in `sem_ir` is a struct type, when
// `want_struct`, or a tuple type otherwise.
static auto IsAggregateSelf(const SemIR::File& sem_ir,
                            SemIR::ConstantId self_const_id, bool want_struct)
    -> bool {
  if (!self_const_id.has_value()) {
    return false;
  }
  auto self_inst_id = sem_ir.constant_values().GetInstId(self_const_id);
  return want_struct ? sem_ir.insts().Is<SemIR::StructType>(self_inst_id)
                     : sem_ir.insts().Is<SemIR::TupleType>(self_inst_id);
}

// Checks whether the program declares a `Core.Copy` impl for any struct type,
// when `want_struct`, or any tuple type otherwise. Only then does a copy of
// such a type need the full lookup. Mirrors `HasUserCopyImplForClass`.
static auto HasUserCopyImplForAggregates(Context& context, bool want_struct)
    -> bool {
  if (context.sem_ir().package_id() != PackageNameId::Core) {
    for (auto [_, impl] : context.impls().enumerate()) {
      if (!impl.interface.interface_id.has_value() ||
          GetCoreInterface(context, impl.interface.interface_id) !=
              SemIR::CoreInterface::Copy ||
          context.insts().GetImportSource(impl.first_decl_id()).has_value()) {
        continue;
      }
      if (IsAggregateSelf(context.sem_ir(),
                          context.constant_values().Get(impl.self_id),
                          want_struct)) {
        return true;
      }
    }
  }
  for (const auto& import_ir : context.import_irs().values()) {
    if (import_ir.sem_ir == nullptr || import_ir.sem_ir == &context.sem_ir()) {
      continue;
    }
    const auto& import_sem_ir = *import_ir.sem_ir;
    for (auto [_, impl] : import_sem_ir.impls().enumerate()) {
      if (!IsCoreInterfaceInFile(import_sem_ir, impl.interface.interface_id,
                                 SemIR::CoreInterface::Copy) ||
          IsDeclaredInCore(import_sem_ir, impl)) {
        continue;
      }
      if (IsAggregateSelf(import_sem_ir,
                          import_sem_ir.constant_values().Get(impl.self_id),
                          want_struct)) {
        return true;
      }
    }
  }
  return false;
}

auto LookupCoreImplWitness(Context& context, SemIR::LocId loc_id,
                           CoreIdentifier interface_name, SemIR::TypeId type_id)
    -> SemIR::InstBlockIdOrError {
  auto interface_id = GetCoreInterfaceId(context, loc_id, interface_name);
  if (!interface_id.has_value()) {
    return SemIR::InstBlockId::None;
  }
  return LookupImplWitness(
      context, loc_id, context.types().GetConstantId(type_id),
      GetInterfaceType(context, interface_id, SemIR::SpecificId::None)
          .AsConstantId(),
      /*diagnose=*/false);
}

// Returns whether the concrete type `type_id` implements a `Core` interface
// with an `impl` declared outside package `Core`.
static auto HasImplOutsideCore(Context& context, SemIR::LocId loc_id,
                               CoreIdentifier interface_name,
                               SemIR::TypeId type_id) -> bool {
  auto witnesses_id =
      LookupCoreImplWitness(context, loc_id, interface_name, type_id);
  return IsUserImplWitness(context, witnesses_id);
}

auto IsAggregateCopiedByCopyOp(Context& context, SemIR::LocId loc_id,
                               SemIR::TypeId type_id) -> bool {
  if (!context.types().IsOneOf<SemIR::StructType, SemIR::TupleType>(type_id)) {
    return false;
  }
  // For a symbolic type, the `impl` is chosen for each specific, and may be
  // a user's `impl` that isn't declared yet, so copy by `Core.Copy`
  // whenever the type implements it. In a specific without such an `impl`,
  // that is the language's own copy, field by field.
  auto type_const_id = context.types().GetConstantId(type_id);
  // A template-dependent type is copied in each instantiation, by the action
  // that `Convert` defers for the target's storage. Without storage the
  // template's body copies it field by field.
  if (context.constant_values().GetDependence(type_const_id) ==
      SemIR::ConstantDependence::Template) {
    return false;
  }
  bool is_concrete = type_const_id.is_concrete();
  // For a concrete type, most programs declare no such `impl`, and need no
  // lookup.
  if (is_concrete &&
      !HasUserCopyImplForAggregates(
          context, context.types().Is<SemIR::StructType>(type_id))) {
    return false;
  }
  if (is_concrete) {
    return HasImplOutsideCore(context, loc_id, CoreIdentifier::Copy, type_id);
  }
  auto witnesses_id =
      LookupCoreImplWitness(context, loc_id, CoreIdentifier::Copy, type_id);
  return witnesses_id.has_value() && !witnesses_id.has_error_value();
}

// Returns whether the complete C++ class or enum with the given scope is
// trivially copyable, as C++ defines it.
static auto IsTriviallyCopyableInCpp(Context& context,
                                     const SemIR::NameScope& scope) -> bool {
  const auto* tag_decl = cast<clang::TagDecl>(
      context.clang_decls().Get(scope.clang_decl_context_id()).decl());
  auto& ast_context = context.ast_context();
  clang::QualType cpp_type = ast_context.getCanonicalTagType(tag_decl);
  return cpp_type.isTriviallyCopyableType(ast_context);
}

auto IsTriviallyCopyable(Context& context, SemIR::LocId loc_id,
                         SemIR::TypeId type_id,
                         llvm::SmallVectorImpl<SemIR::TypeId>* unchecked)
    -> bool {
  llvm::SmallVector<SemIR::ClassType> classes;
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto current_id = worklist.pop_back_val();
    auto inst = context.types().GetAsInst(current_id);
    // Keep the array's own operations. No element exists at a known zero bound.
    auto array = inst.TryAs<SemIR::ArrayType>();
    if ((array && context.sem_ir().GetZExtIntValue(array->bound_id) == 0) ||
        AddPartsOfAggregate(context, current_id, worklist)) {
      if (unchecked) {
        unchecked->push_back(current_id);
      }
      continue;
    }
    auto class_type = inst.TryAs<SemIR::ClassType>();
    if (!class_type) {
      if (TryGetDestroyFormatFromKind(inst.kind()) != DestroyFormat::Trivial) {
        return false;
      }
      // A trivial built-in subobject operation doesn't establish which
      // Copy or DestroyImpl impl lookup selects, for example for a pointer.
      if (unchecked) {
        unchecked->push_back(current_id);
      }
      continue;
    }

    const auto& class_info = context.classes().Get(class_type->class_id);
    const auto& scope = context.name_scopes().Get(class_info.scope_id);
    if (scope.is_cpp_scope()) {
      if (!IsTriviallyCopyableInCpp(context, scope)) {
        return false;
      }
      if (unchecked) {
        unchecked->push_back(current_id);
      }
      continue;
    }

    auto object_repr_id = GetAdaptedTypeOrObjectRepr(context, *class_type);
    if (!object_repr_id.has_value() || !object_repr_id.is_concrete()) {
      return false;
    }
    classes.push_back(*class_type);
    if (class_info.is_choice) {
      if (!AppendChoiceParts(context, *class_type, ChoiceParts::All,
                             worklist)) {
        return false;
      }
    } else {
      worklist.push_back(object_repr_id);
    }
  }

  // Ask about impls only if all parts are trivially copyable: this looks up the
  // destructors of C++ classes.
  return llvm::none_of(classes, [&](SemIR::ClassType class_type) {
    // The impls of `Core.Array` in the prelude only destroy the elements.
    auto object_repr_id = GetAdaptedTypeOrObjectRepr(context, class_type);
    return (!context.types().Is<SemIR::ArrayType>(object_repr_id) &&
            IsDestroyedByImpl(context, loc_id, class_type)) ||
           IsCopiedByUserImpl(context, loc_id, class_type);
  });
}

static auto AreTrivialChoiceParts(Context& context, SemIR::LocId loc_id,
                                  llvm::ArrayRef<SemIR::TypeId> parts) -> bool {
  llvm::SmallVector<SemIR::TypeId> unchecked;
  for (auto type_id : parts) {
    if (!IsTriviallyCopyable(context, loc_id, type_id, &unchecked)) {
      return false;
    }
  }
  return llvm::none_of(unchecked, [&](SemIR::TypeId type_id) {
    return HasImplOutsideCore(context, loc_id, CoreIdentifier::Copy, type_id) ||
           HasImplOutsideCore(context, loc_id, CoreIdentifier::DestroyImpl,
                              type_id);
  });
}

auto HasOnlyTrivialPayloads(Context& context, SemIR::LocId loc_id,
                            SemIR::ClassType class_type) -> bool {
  llvm::SmallVector<SemIR::TypeId> parts;
  return AppendChoiceParts(context, class_type, ChoiceParts::All, parts) &&
         AreTrivialChoiceParts(context, loc_id, parts);
}

auto IsTrivialUncheckedPart(Context& context, SemIR::LocId loc_id,
                            SemIR::TypeId type_id) -> bool {
  // A type can have no user copy operation and still lack Copy altogether.
  return CheckChoicePayloadOperations(context, loc_id, type_id) ==
             ChoicePayloadStatus::Admitted &&
         AreTrivialChoiceParts(context, loc_id, {type_id});
}

auto FindNontrivialUncheckedPart(Context& context, SemIR::LocId loc_id,
                                 SemIR::TypeId type_id) -> SemIR::TypeId {
  // Keep the nested payload restriction until deferred copies support
  // composite payloads. Follow the stored subobjects of each choice.
  Set<SemIR::TypeInstId, 16> seen;
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto id = context.types().GetUnqualifiedType(worklist.pop_back_val());
    if (!seen.Insert(context.types().GetTypeInstId(id)).is_inserted()) {
      continue;
    }
    auto inst = context.types().GetAsInst(id);
    if (auto array = inst.TryAs<SemIR::ArrayType>();
        array && context.sem_ir().GetZExtIntValue(array->bound_id) == 0) {
      continue;
    }
    if (auto cls = inst.TryAs<SemIR::ClassType>()) {
      auto repr = GetAdaptedTypeOrObjectRepr(context, *cls);
      if (!repr.has_value() || !repr.is_concrete() ||
          repr == SemIR::ErrorInst::TypeId) {
        return id;
      }
      if (context.classes().Get(cls->class_id).is_choice) {
        llvm::SmallVector<SemIR::TypeId> unchecked_parts;
        if (!AppendChoiceParts(context, *cls, ChoiceParts::Unchecked,
                               unchecked_parts)) {
          return id;
        }
        for (auto part : unchecked_parts) {
          if (!IsTrivialUncheckedPart(context, loc_id, part)) {
            return part;
          }
        }
      }
      worklist.push_back(repr);
    } else {
      AddPartsOfAggregate(context, id, worklist);
    }
  }
  return SemIR::TypeId::None;
}

// Calls `SelfDestruct(ref self.<field>)` for a field in a `StructType`.
// `abstract_base_type_id` is the type of the `.base` field if that is an
// abstract class. It is destroyed as `partial Base`
// (docs/design/values.md, "Core.SubobjectDestroy"), because an abstract class
// doesn't implement `Core.SubobjectDestroy`.
static auto DestroyStructFields(
    Context& context, SemIR::LocId loc_id, SemIR::InstId callee_self_param_id,
    llvm::ArrayRef<SemIR::StructTypeField> struct_fields,
    SemIR::TypeId abstract_base_type_id = SemIR::TypeId::None) -> void {
  for (auto i = static_cast<std::int64_t>(struct_fields.size()) - 1; i >= 0;
       --i) {
    auto member_id = PerformMemberAccess(context, loc_id, callee_self_param_id,
                                         struct_fields[i].name_id);
    if (abstract_base_type_id.has_value() &&
        struct_fields[i].name_id == SemIR::NameId::Base) {
      member_id = AddInst<SemIR::AsCompatible>(
          context, loc_id,
          {.type_id = GetQualifiedType(context, abstract_base_type_id,
                                       SemIR::TypeQualifiers::Partial),
           .source_id = member_id});
    }
    auto self_destruct_call = BuildSelfDestructCall(context, member_id);
    if (self_destruct_call.has_value()) {
      DiscardExpr(context, self_destruct_call);
    }
  }
}

// Calls `emit_arm` for each alternative of the `choice` `class_type`, in a
// block that runs if `choice_id` holds that alternative. An arm that returns
// leaves the rest to the others.
static auto EmitChoiceArms(
    Context& context, SemIR::LocId loc_id, SemIR::InstId choice_id,
    SemIR::ClassType class_type,
    llvm::function_ref<auto(const SemIR::ChoiceAlternative&)->void> emit_arm)
    -> void {
  // Copied, since an arm can add classes.
  auto alternatives =
      context.classes().Get(class_type.class_id).choice_alternatives;
  auto discriminant_type_id = GetChoiceDiscriminantType(
      context, context.insts().Get(choice_id).type_id());
  for (const auto& alternative : llvm::ArrayRef(alternatives).drop_back()) {
    auto cond_id = EmitChoiceDiscriminantTest(
        context, loc_id, choice_id, *discriminant_type_id, alternative.index);
    auto arm_block_id = context.inst_blocks().AddPlaceholder();
    auto next_block_id = context.inst_blocks().AddPlaceholder();
    AddInst<SemIR::BranchIf>(context, loc_id,
                             {.target_id = arm_block_id, .cond_id = cond_id});
    AddInst<SemIR::Branch>(context, loc_id, {.target_id = next_block_id});
    context.inst_block_stack().Pop();

    context.inst_block_stack().Push(arm_block_id);
    context.region_stack().AddToRegion(arm_block_id, loc_id);
    emit_arm(alternative);
    context.inst_block_stack().Pop();

    context.inst_block_stack().Push(next_block_id);
    context.region_stack().AddToRegion(next_block_id, loc_id);
  }
  emit_arm(alternatives.back());
}

// Returns the parts of the payload of an alternative of the `choice` `self_id`.
static auto EmitChoicePayloadPartAccesses(
    Context& context, SemIR::LocId loc_id, SemIR::InstId self_id,
    const SemIR::ChoiceAlternative& alternative)
    -> llvm::SmallVector<SemIR::InstId> {
  auto payload_id = EmitChoicePayloadFieldAccess(
      context, loc_id, self_id, alternative.payload_field_index);
  llvm::SmallVector<SemIR::TypeId> type_ids;
  AddPartsOfAggregate(context, context.insts().Get(payload_id).type_id(),
                      type_ids);
  llvm::SmallVector<SemIR::InstId> part_ids;
  for (auto [i, type_id] : llvm::enumerate(type_ids)) {
    part_ids.push_back(
        AddInst<SemIR::TupleAccess>(context, loc_id,
                                    {.type_id = type_id,
                                     .tuple_id = payload_id,
                                     .index = SemIR::ElementIndex(i)}));
  }
  return part_ids;
}

// Destroys the payload of the current alternative of the `choice` `self_id`.
// Each arm but the last returns from the function.
static auto DestroyChoicePayload(Context& context, SemIR::LocId loc_id,
                                 SemIR::InstId self_id,
                                 SemIR::ClassType class_type) -> void {
  if (HasOnlyTrivialPayloads(context, loc_id, class_type)) {
    return;
  }
  const auto& last =
      context.classes().Get(class_type.class_id).choice_alternatives.back();
  auto last_index = last.index;
  EmitChoiceArms(context, loc_id, self_id, class_type,
                 [&](const SemIR::ChoiceAlternative& alternative) {
                   if (alternative.payload_field_index >= 0) {
                     auto part_ids = EmitChoicePayloadPartAccesses(
                         context, loc_id, self_id, alternative);
                     for (size_t i = part_ids.size(); i != 0; --i) {
                       auto call_id =
                           BuildSelfDestructCall(context, part_ids[i - 1]);
                       if (call_id.has_value()) {
                         DiscardExpr(context, call_id);
                       }
                     }
                   }
                   if (alternative.index != last_index) {
                     BuildReturnWithNoExpr(context, loc_id);
                   }
                 });
}

// Returns the body for `SubobjectDestroy.Op`.
static auto MakeSubobjectDestroyOpBody(Context& context, SemIR::LocId loc_id,
                                       SemIR::InstId callee_self_param_id,
                                       SemIR::TypeId self_type_id) -> void {
  // A qualifier doesn't change what the subobjects are. Without it, the base of
  // a `partial` object has the type that the class names, which can be a C++
  // class.
  while (auto qualified_type =
             context.types().TryGetAs<SemIR::AnyQualifiedType>(self_type_id)) {
    if (qualified_type->kind == SemIR::MaybeUnformedType::Kind) {
      break;
    }
    self_type_id =
        context.types().GetTypeIdForTypeInstId(qualified_type->inner_id);
  }
  auto self_id = callee_self_param_id;
  if (context.insts().Get(self_id).type_id() != self_type_id) {
    self_id = AddInst<SemIR::AsCompatible>(
        context, loc_id, {.type_id = self_type_id, .source_id = self_id});
  }

  auto inst = context.types().GetAsInst(self_type_id);
  CARBON_KIND_SWITCH(inst) {
    case SemIR::ArrayType::Kind: {
      return;
    }
    case CARBON_KIND(SemIR::ClassType class_type): {
      const auto& class_info = context.classes().Get(class_type.class_id);
      if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
        // A qualified C++ object is destroyed by the destructor of its class,
        // which the witness for the unqualified class calls.
        DiscardExpr(
            context,
            BuildUnaryOperator(
                context, loc_id,
                {.interface_name = CoreIdentifier::SubobjectDestroy}, self_id));
        return;
      }
      if (class_info.is_choice) {
        DestroyChoicePayload(context, loc_id, self_id, class_type);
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
        if (context.types().IsOneOf<SemIR::ArrayType, SemIR::MaybeUnformedType>(
                adapted_type_id)) {
          return;
        }
        auto adapted_id = AddInst<SemIR::AsCompatible>(
            context, loc_id,
            {.type_id = adapted_type_id, .source_id = self_id});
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
          context, loc_id, self_id,
          ClassFieldsForDestruction(class_info.GetStructTypeFields(
              context.sem_ir(), class_type.specific_id)),
          GetAbstractBaseType(context, class_info, class_type.specific_id));
      return;
    }
    case CARBON_KIND(SemIR::CustomLayoutType custom_layout_type): {
      // A native custom-layout type is a choice payload region or a union
      // representation. A union's fields are trivially destructible
      // (docs/design/unions.md, "Field rules in 0.1"); a choice payload
      // is destroyed by `DestroyChoicePayload`, which knows the alternative.
      (void)custom_layout_type;
      return;
    }
    case SemIR::MaybeUnformedType::Kind: {
      // Only the owner of a `Core.MaybeUnformed(T)` knows whether it holds a
      // value, as `Core.Optional(T)` does, so its owner destroys that value.
      return;
    }
    case CARBON_KIND(SemIR::StructType struct_type): {
      DestroyStructFields(
          context, loc_id, self_id,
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
                context, loc_id, self_id,
                AddInst(context, loc_id,
                        SemIR::IntValue{
                            .type_id = GetSingletonType(
                                context, SemIR::IntLiteralType::TypeInstId),
                            .int_id = int_id})));
      }
      return;
    }
    default: {
      CARBON_FATAL("Unexpected type for MakeSubobjectDestroyOpBody: {0}", inst);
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

// For an adapter A of D, implement Op(self: A) -> A by calling D's Op once.
// Keep its result an initializer so returning it doesn't ask A to copy again.
static auto MakeExtendingCopyOpBody(Context& context, SemIR::LocId loc_id,
                                    const SemIR::Function& function,
                                    SemIR::TypeId self_type_id,
                                    SemIR::SpecificInterface copy,
                                    SemIR::TypeId adapted_type_id,
                                    SemIR::InstId adapted_witness_id) -> bool {
  auto repr = SemIR::InitRepr::ForType(context.sem_ir(), self_type_id);
  if (!repr.is_valid()) {
    // Checking the function signature diagnosed the invalid return type.
    BuildReturnWithExpr(context, loc_id, SemIR::ErrorInst::InstId);
    return false;
  }

  // The adapted view of the return slot must dominate the call whose
  // temporary storage it replaces.
  auto params = context.inst_blocks().Get(function.call_params_id);
  auto out_id = SemIR::InstId::None;
  auto adapted_out_id = SemIR::InstId::None;
  if (repr.MightBeInPlace()) {
    CARBON_CHECK(function.call_param_ranges.return_size() == 1);
    out_id = params[function.call_param_ranges.return_begin().index];
    adapted_out_id = AddInst<SemIR::AsCompatible>(
        context, loc_id, {.type_id = adapted_type_id, .source_id = out_id});
  }

  auto self_id = AddInst<SemIR::AsCompatible>(
      context, loc_id,
      {.type_id = adapted_type_id, .source_id = params.front()});
  auto op_id = BindSelectedWitnessMethod(context, loc_id, self_id, copy,
                                         adapted_witness_id, function.name_id);
  auto init_id = op_id == SemIR::ErrorInst::InstId
                     ? SemIR::ErrorInst::InstId
                     : PerformCall(context, loc_id, op_id, {},
                                   /*is_desugared=*/true);
  if (init_id != SemIR::ErrorInst::InstId) {
    // Inlining a thunk can leave its result unconverted to D.
    PendingBlock target_block(&context);
    init_id = Convert(context, loc_id, init_id,
                      {.kind = ConversionTarget::Kind::Initializing,
                       .type_id = adapted_type_id,
                       .storage_id = adapted_out_id,
                       .storage_access_block = &target_block});
  }
  if (init_id == SemIR::ErrorInst::InstId) {
    BuildReturnWithExpr(context, loc_id, init_id);
    return false;
  }

  auto result_id = AddInst<SemIR::AsCompatible>(
      context, loc_id, {.type_id = self_type_id, .source_id = init_id});
  if (out_id.has_value()) {
    // The call already initializes the slot through its D view.
    AddReturnInstWithCleanups(context, loc_id,
                              {.expr_id = result_id, .dest_id = out_id});
  } else {
    BuildReturnWithExpr(context, loc_id, result_id);
  }
  return true;
}

auto BuildExtendingCopyWitness(Context& context, SemIR::LocId loc_id,
                               SemIR::ConstantId query_self_const_id,
                               SemIR::SpecificInterface copy,
                               SemIR::TypeId adapted_type_id,
                               SemIR::InstId adapted_witness_id)
    -> SemIR::InstId {
  if (adapted_witness_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  auto name_id = context.core_identifiers().AddNameId(CoreIdentifier::Op);
  auto key = MakeGeneratedFunctionKey(context, copy, self_type_id, name_id);
  auto [decl_id, function_id] = TryGetGeneratedFunction(context, key);
  if (!decl_id.has_value()) {
    const auto& interface = context.interfaces().Get(copy.interface_id);
    std::tie(decl_id, function_id) = MakeGeneratedFunctionDecl(
        context, loc_id,
        {.parent_scope_id = interface.scope_with_self_id,
         .name_id = name_id,
         .self_type_id = self_type_id,
         .self_kind = ParamPatternKind::Value,
         .return_type_id = self_type_id});

    context.inst_block_stack().Push();
    StartFunctionDefinition(context, decl_id, function_id);
    bool ok = MakeExtendingCopyOpBody(
        context, loc_id, context.functions().Get(function_id), self_type_id,
        copy, adapted_type_id, adapted_witness_id);
    FinishFunctionDefinition(context, function_id);
    context.inst_block_stack().Pop();
    if (!ok) {
      return SemIR::ErrorInst::InstId;
    }

    auto generated_id = context.generated_functions().Add(
        {.canonical_key = key,
         .function_id = function_id,
         .decl_id = decl_id,
         .builtin_function_kind = SemIR::BuiltinFunctionKind::None});
    context.functions().Get(function_id).SetGenerated(generated_id);
  }
  return BuildCustomWitness(context, loc_id, query_self_const_id, copy,
                            {decl_id});
}

// Returns the class of the query self, or null if the self is not a class
// type.
static auto TryGetQuerySelfClass(Context& context,
                                 SemIR::ConstantId query_self_const_id)
    -> const SemIR::Class* {
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  auto class_type = context.insts().TryGetAs<SemIR::ClassType>(self_inst_id);
  if (!class_type) {
    return nullptr;
  }
  return &context.classes().Get(class_type->class_id);
}

// Returns the function `Core.Copy.Op` of `self_type_id`, whose body
// `build_body` adds for the parameter `self` that it is given.
static auto MakeCopyOpFunction(
    Context& context, SemIR::LocId loc_id, SemIR::TypeId self_type_id,
    SemIR::InterfaceId interface_id,
    llvm::function_ref<auto(SemIR::InstId)->void> build_body) -> SemIR::InstId;

// A literal in a generated Copy.Op has no parse node of its own.
static auto AddGeneratedStructLiteral(Context& context, SemIR::InstId self_id,
                                      SemIR::TypeId type_id,
                                      llvm::ArrayRef<SemIR::InstId> element_ids)
    -> SemIR::InstId {
  auto loc_id = context.insts().GetLocIdForDesugaring(self_id);
  if (loc_id.kind() == SemIR::LocId::Kind::ImportIRInstId) {
    // A direct import location would say the literal itself was imported.
    // Keep the source location through the generated function's local self.
    loc_id = SemIR::LocId(self_id);
  }
  return AddInst(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), loc_id,
                   SemIR::StructLiteral{
                       .type_id = type_id,
                       .elements_id = context.inst_blocks().Add(element_ids)}));
}

// Returns a copy of the `choice` `self_id`. If its alternative has a payload,
// that is a call of the alternative's constructor, which copies each part.
// Otherwise it is only the discriminant.
static auto CopyChoice(Context& context, SemIR::LocId loc_id,
                       SemIR::InstId self_id, SemIR::ClassType class_type)
    -> void {
  auto self_type_id = context.insts().Get(self_id).type_id();
  EmitChoiceArms(
      context, loc_id, self_id, class_type,
      [&](const SemIR::ChoiceAlternative& alternative) {
        if (alternative.payload_field_index < 0) {
          auto discriminant_type_id =
              *GetChoiceDiscriminantType(context, self_type_id);
          auto fields_id = context.struct_type_fields().AddCanonical(
              {{.name_id = SemIR::NameId::ChoiceDiscriminant,
                .type_inst_id =
                    context.types().GetTypeInstId(discriminant_type_id)}});
          auto discriminant_id = AddInst<SemIR::ClassElementAccess>(
              context, loc_id,
              {.type_id = discriminant_type_id,
               .base_id = self_id,
               .index = SemIR::ElementIndex(0)});
          BuildReturnWithExpr(
              context, loc_id,
              AddGeneratedStructLiteral(context, self_id,
                                        GetStructType(context, fields_id),
                                        {discriminant_id}));
          return;
        }

        auto args = EmitChoicePayloadPartAccesses(context, loc_id, self_id,
                                                  alternative);
        auto constructor_id = PerformMemberAccess(
            context, loc_id, context.types().GetTypeInstId(self_type_id),
            alternative.name_id);
        BuildReturnWithExpr(context, loc_id,
                            PerformCall(context, loc_id, constructor_id, args,
                                        /*is_desugared=*/true));
      });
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
// member deletes it. Unlike for choices, this witness shadows a user `impl as
// Core.Copy` written inside a union body (the custom-witness dispatch
// precedes candidate-impl iteration for a union self), because a union is
// always copied as bytes.
//
// A choice whose payloads are all trivially copyable is copied as bytes as
// well, like a C++ enum. Any other choice gets an `Op` that copies the payload
// of its alternative (docs/design/ownership.md, rule 7). A choice is only
// definable if each payload can be copied, including a parameter whose
// copy was deferred until the choice type became concrete.
//
// For a choice self this witness is the least specific candidate
// (`IsFallbackCustomWitness`): impl lookup tries the candidate `impl`s first,
// so a user out-of-line `impl <choice> as Core.Copy` is used in its place, and
// an `impl` declared after a use that took this witness is diagnosed; pinned by
// check/testdata/choice/alternative_copy.carbon. For a native union this
// witness still precedes the candidates, since a union is always copied as
// bytes.
static auto LookupChoiceCopyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  const auto* class_info_ptr =
      TryGetQuerySelfClass(context, query_self_const_id);
  if (!class_info_ptr) {
    return std::nullopt;
  }
  const auto& class_info = *class_info_ptr;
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

  if (class_info.is_choice) {
    auto class_type = context.insts().GetAs<SemIR::ClassType>(
        context.constant_values().GetInstId(
            GetCanonicalFacet(context.sem_ir(), query_self_const_id)));
    // A constraint can ask for Copy before any object has been formed.
    // GetChoicePayloadInfo needs the definition block for this specific.
    // Even an entirely deferred copy requires a concrete payload witness.
    if (class_type.specific_id.has_value() &&
        llvm::any_of(class_info.choice_alternatives, [](const auto& alt) {
          return alt.payload_field_index >= 0;
        })) {
      auto type_id =
          GetClassType(context, class_type.class_id, class_type.specific_id);
      if (!TryToCompleteType(context, type_id, loc_id)) {
        if (HasRejectedChoiceLayout(context, class_type.specific_id)) {
          return SemIR::ErrorInst::InstId;
        }
        return std::nullopt;
      }
      if (context.specifics().HasError(class_type.specific_id)) {
        return SemIR::ErrorInst::InstId;
      }
    }
    if (!HasOnlyTrivialPayloads(context, loc_id, class_type)) {
      auto op_id = MakeCopyOpFunction(
          context, loc_id,
          GetFacetAccessType(context, context.constant_values().GetInstId(
                                          query_self_const_id)),
          query_specific_interface.interface_id, [&](SemIR::InstId self_id) {
            CopyChoice(context, loc_id, self_id, class_type);
          });
      return BuildCustomWitness(context, loc_id, query_self_const_id,
                                query_specific_interface, {op_id});
    }
  }

  // The generated `Op` is canonicalized per (interface, self) by
  // `MakeBuiltinOperatorFunction` (upstream #7729), so no mangling-hint scope
  // is passed any more.
  return BuildPrimitiveCopyWitness(context, loc_id, query_self_const_id,
                                   query_specific_interface);
}

static auto MakeCopyOpFunction(
    Context& context, SemIR::LocId loc_id, SemIR::TypeId self_type_id,
    SemIR::InterfaceId interface_id,
    llvm::function_ref<auto(SemIR::InstId)->void> build_body) -> SemIR::InstId {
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
  build_body(self_param_id);
  FinishFunctionDefinition(context, function_id);
  context.inst_block_stack().Pop();
  return decl_id;
}

// Builds the body of `Copy.Op` for a struct type:
// `return {.a = self.a.(Core.Copy.Op)(), ...};`: each field is copied by its
// own type's `Core.Copy` impl, in field order, and initializes its field of
// the return in place. A field of struct or tuple type is copied by that
// type's own `Core.Copy`, so a user's `impl` for it is used.
static auto CopyStruct(Context& context, SemIR::LocId loc_id,
                       SemIR::InstId self_param_id, SemIR::TypeId self_type_id)
    -> void {
  auto fields_id =
      context.types().GetAs<SemIR::StructType>(self_type_id).fields_id;
  llvm::SmallVector<SemIR::InstId> copy_ids;
  for (auto [i, field] :
       llvm::enumerate(context.struct_type_fields().Get(fields_id))) {
    auto field_id = AddInst<SemIR::StructAccess>(
        context, loc_id,
        {.type_id = context.types().GetTypeIdForTypeInstId(field.type_inst_id),
         .struct_id = self_param_id,
         .index = SemIR::ElementIndex(i)});
    copy_ids.push_back(BuildUnaryOperator(
        context, loc_id, {.interface_name = CoreIdentifier::Copy}, field_id));
  }
  auto copy_id =
      AddGeneratedStructLiteral(context, self_param_id, self_type_id, copy_ids);
  BuildReturnWithExpr(context, loc_id, copy_id);
}

// Returns the custom witness that a struct type implements `Core.Copy`, or
// nullopt for every other self. A struct type is copied field-wise, so it
// implements `Core.Copy` when the type of each of its fields does
// (docs/design/classes.md, "Operations performed field-wise"). See
// `LookupCustomWitness`. As for choices, this witness is the least specific
// candidate (`IsFallbackCustomWitness`): a user's `impl {.c: C} as Core.Copy`
// is used in its place, and one declared after a use that took this witness
// is diagnosed.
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
  auto op_id = MakeCopyOpFunction(
      context, loc_id, self_type_id, query_specific_interface.interface_id,
      [&](SemIR::InstId self_id) {
        CopyStruct(context, loc_id, self_id, self_type_id);
      });
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {op_id});
}

// Returns the single type argument of `specific_interface`, or `None`.
static auto GetSingleInterfaceTypeArg(
    Context& context, SemIR::SpecificInterface specific_interface)
    -> SemIR::TypeId {
  if (!specific_interface.specific_id.has_value()) {
    return SemIR::TypeId::None;
  }
  auto args = context.inst_blocks().Get(
      context.specifics().Get(specific_interface.specific_id).args_id);
  if (args.size() != 1) {
    return SemIR::TypeId::None;
  }
  auto arg_const_id = context.constant_values().Get(args[0]);
  if (!arg_const_id.has_value() ||
      context.insts()
              .Get(context.constant_values().GetInstId(arg_const_id))
              .type_id() != SemIR::TypeType::TypeId) {
    return SemIR::TypeId::None;
  }
  return context.types().GetTypeIdForTypeConstantId(arg_const_id);
}

// For each field of the struct type `self_fields_id`, returns the index of the
// field of `other_fields_id` with the same name, or nullopt when the two
// struct types do not have the same set of field names.
static auto MatchStructFieldsByName(Context& context,
                                    SemIR::StructTypeFieldsId self_fields_id,
                                    SemIR::StructTypeFieldsId other_fields_id)
    -> std::optional<llvm::SmallVector<int>> {
  auto self_fields = context.struct_type_fields().Get(self_fields_id);
  auto other_fields = context.struct_type_fields().Get(other_fields_id);
  if (self_fields.size() != other_fields.size()) {
    return std::nullopt;
  }
  llvm::SmallVector<int> other_index;
  for (auto self_field : self_fields) {
    const auto* it =
        llvm::find_if(other_fields, [&](SemIR::StructTypeField other) {
          return other.name_id == self_field.name_id;
        });
    if (it == other_fields.end()) {
      return std::nullopt;
    }
    other_index.push_back(it - other_fields.begin());
  }
  return other_index;
}

auto AppendStructFieldTypes(
    Context& context, SemIR::TypeId lhs, SemIR::TypeId rhs,
    llvm::SmallVectorImpl<std::pair<SemIR::TypeId, SemIR::TypeId>>& pairs)
    -> std::optional<llvm::SmallVector<int>> {
  auto& types = context.types();
  auto left = types.TryGetAs<SemIR::StructType>(lhs);
  auto right = types.TryGetAs<SemIR::StructType>(rhs);
  if (!left || !right) {
    return std::nullopt;
  }
  auto indices =
      MatchStructFieldsByName(context, left->fields_id, right->fields_id);
  if (!indices) {
    return std::nullopt;
  }
  auto left_fields = context.struct_type_fields().Get(left->fields_id);
  auto right_fields = context.struct_type_fields().Get(right->fields_id);
  for (auto [i, field] : llvm::enumerate(left_fields)) {
    auto other = right_fields[(*indices)[i]];
    pairs.emplace_back(types.GetTypeIdForTypeInstId(field.type_inst_id),
                       types.GetTypeIdForTypeInstId(other.type_inst_id));
  }
  return indices;
}

// Makes `EqWith(Other).Equal` or `EqWith(Other).NotEqual` for the struct type
// `self_type_id` compared with the struct type `other_type_id`. The body
// compares the fields in the order of `self_type_id`, each with its own
// type's operator, and returns as soon as one comparison decides the result,
// like the prelude's tuple impl:
//
//   Equal:    if (not (self.a == other.a)) { return false; } ... return true;
//   NotEqual: if (self.a != other.a) { return true; } ... return false;
static auto MakeStructCompareFunction(
    Context& context, SemIR::LocId loc_id, SemIR::TypeId self_type_id,
    SemIR::TypeId other_type_id,
    SemIR::SpecificInterface query_specific_interface, CoreIdentifier op_name,
    llvm::ArrayRef<int> other_index) -> SemIR::InstId {
  auto name_id = context.core_identifiers().AddNameId(op_name);
  const auto& interface =
      context.interfaces().Get(query_specific_interface.interface_id);
  auto canonical_key = MakeGeneratedFunctionKey(
      context, query_specific_interface, self_type_id, name_id);
  auto [decl_id, function_id] = TryGetGeneratedFunction(context, canonical_key);
  if (decl_id.has_value()) {
    return decl_id;
  }

  auto bool_type_id = GetSingletonType(context, SemIR::BoolType::TypeInstId);
  SemIR::TypeId param_type_ids[] = {other_type_id};
  ParamPatternKind param_kinds[] = {ParamPatternKind::Value};
  std::tie(decl_id, function_id) = MakeGeneratedFunctionDecl(
      context, loc_id,
      {.parent_scope_id = interface.scope_with_self_id,
       .name_id = name_id,
       .self_type_id = self_type_id,
       .self_kind = ParamPatternKind::Value,
       .param_type_ids = param_type_ids,
       .param_kinds = param_kinds,
       .return_form = ReturnExprAsForm(
           context, loc_id, context.types().GetTypeInstId(bool_type_id))});
  auto& function = context.functions().Get(function_id);
  function.SetGenerated(context.generated_functions().Add(
      {.canonical_key = canonical_key,
       .function_id = function_id,
       .decl_id = decl_id,
       .builtin_function_kind = SemIR::BuiltinFunctionKind::None}));

  auto call_params = context.inst_blocks().Get(function.call_params_id);
  CARBON_CHECK(call_params.size() == 3,
               "`EqWith` functions take `self`, `other` and a return slot");
  auto self_param_id = call_params[0];
  auto other_param_id = call_params[1];

  bool is_equal = op_name == CoreIdentifier::Equal;
  auto self_fields_id =
      context.types().GetAs<SemIR::StructType>(self_type_id).fields_id;
  auto other_fields_id =
      context.types().GetAs<SemIR::StructType>(other_type_id).fields_id;

  context.inst_block_stack().Push();
  StartFunctionDefinition(context, decl_id, function_id);
  for (auto [i, self_field] :
       llvm::enumerate(context.struct_type_fields().Get(self_fields_id))) {
    auto other_field =
        context.struct_type_fields().Get(other_fields_id)[other_index[i]];
    auto lhs_id = AddInst<SemIR::StructAccess>(
        context, loc_id,
        {.type_id =
             context.types().GetTypeIdForTypeInstId(self_field.type_inst_id),
         .struct_id = self_param_id,
         .index = SemIR::ElementIndex(i)});
    auto rhs_id = AddInst<SemIR::StructAccess>(
        context, loc_id,
        {.type_id =
             context.types().GetTypeIdForTypeInstId(other_field.type_inst_id),
         .struct_id = other_param_id,
         .index = SemIR::ElementIndex(other_index[i])});
    SemIR::InstId interface_args[] = {other_field.type_inst_id};
    auto result_id =
        BuildBinaryOperator(context, loc_id,
                            {.interface_name = CoreIdentifier::EqWith,
                             .interface_args_ref = interface_args,
                             .op_name = op_name},
                            lhs_id, rhs_id);
    auto cond_id = ConvertToBoolValue(context, loc_id, result_id);

    // Branch to a block that returns the decided result, or on to the next
    // field.
    auto decided_block_id = context.inst_blocks().AddPlaceholder();
    auto next_block_id = context.inst_blocks().AddPlaceholder();
    AddInst<SemIR::BranchIf>(
        context, loc_id,
        {.target_id = is_equal ? next_block_id : decided_block_id,
         .cond_id = cond_id});
    AddInst<SemIR::Branch>(
        context, loc_id,
        {.target_id = is_equal ? decided_block_id : next_block_id});
    context.inst_block_stack().Pop();

    context.inst_block_stack().Push(decided_block_id);
    context.region_stack().AddToRegion(decided_block_id, loc_id);
    BuildReturnWithExpr(
        context, loc_id,
        MakeBoolLiteral(context, loc_id, SemIR::BoolValue::From(!is_equal)));
    context.inst_block_stack().Pop();

    context.inst_block_stack().Push(next_block_id);
    context.region_stack().AddToRegion(next_block_id, loc_id);
  }
  BuildReturnWithExpr(
      context, loc_id,
      MakeBoolLiteral(context, loc_id, SemIR::BoolValue::From(is_equal)));
  FinishFunctionDefinition(context, function_id);
  context.inst_block_stack().Pop();
  return decl_id;
}

// Returns the custom witness that a struct type implements `Core.EqWith` of
// another struct type, or nullopt for every other query. Two struct values
// are compared field-wise when both struct types have the same set of field
// names, in any order, and each pair of fields with the same name can be
// compared (docs/design/classes.md, "Operations performed field-wise"). The
// witness is the least specific candidate (`IsFallbackCustomWitness`), so a
// user's `impl` for one struct type is used in its place. See
// `LookupCustomWitness`.
static auto LookupStructEqWithWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  if (!context.insts().Is<SemIR::StructType>(self_inst_id)) {
    return std::nullopt;
  }
  auto other_type_id =
      GetSingleInterfaceTypeArg(context, query_specific_interface);
  if (!other_type_id.has_value()) {
    return std::nullopt;
  }
  llvm::SmallVector<std::pair<SemIR::TypeId, SemIR::TypeId>> field_types;
  auto other_index = AppendStructFieldTypes(
      context, context.types().GetTypeIdForTypeInstId(self_inst_id),
      other_type_id, field_types);
  if (!other_index) {
    return std::nullopt;
  }

  const auto& interface =
      context.interfaces().Get(query_specific_interface.interface_id);
  for (auto [left, right] : field_types) {
    auto field_interface = MakeCoreSpecificInterface(
        context, loc_id, query_specific_interface.interface_id,
        interface.generic_id, {right});
    auto witnesses_id = LookupImplWitness(
        context, loc_id, left.AsConstantId(),
        GetInterfaceType(context, field_interface.interface_id,
                         field_interface.specific_id)
            .AsConstantId(),
        /*diagnose=*/false);
    if (!witnesses_id.has_value() || witnesses_id.has_error_value()) {
      return std::nullopt;
    }
  }

  if (!build_witness || query_self_const_id.is_symbolic() ||
      context.types().GetConstantId(other_type_id).is_symbolic()) {
    // The struct types can be compared, but the witness is built later, for
    // each concrete pair: the `LookupChoiceCopyWitness` posture.
    return SemIR::InstId::None;
  }

  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  auto equal_id = MakeStructCompareFunction(
      context, loc_id, self_type_id, other_type_id, query_specific_interface,
      CoreIdentifier::Equal, *other_index);
  auto not_equal_id = MakeStructCompareFunction(
      context, loc_id, self_type_id, other_type_id, query_specific_interface,
      CoreIdentifier::NotEqual, *other_index);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {equal_id, not_equal_id});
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

// The default `Core.DestroyImpl`, whose `Op` does nothing, for a type that
// implements `Core.SubobjectDestroy`: "The toolchain implements `Destroy.Op` as
// a built-in operation for all types that use the default"
// (docs/design/values.md, "`Core.Destroy`"). It is a fallback witness
// (`IsFallbackCustomWitness`), considered after the candidate `impl`s.
static auto LookupDefaultDestroyImplWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  auto subobject_destroy_id =
      GetCoreInterfaceId(context, loc_id, CoreIdentifier::SubobjectDestroy);
  if (!subobject_destroy_id.has_value()) {
    return std::nullopt;
  }
  // By impl lookup, so that a facet constrained by `SubobjectDestroy` counts.
  auto witnesses_id = LookupImplWitness(
      context, loc_id, query_self_const_id,
      GetInterfaceType(context, subobject_destroy_id, SemIR::SpecificId::None)
          .AsConstantId(),
      /*diagnose=*/false);
  if (witnesses_id.has_error_value()) {
    return SemIR::ErrorInst::InstId;
  }
  if (!witnesses_id.has_value()) {
    return std::nullopt;
  }
  if (!build_witness || query_self_const_id.is_symbolic()) {
    return SemIR::InstId::None;
  }
  return BuildTrivialSubobjectDestroyWitness(
      context, loc_id, query_self_const_id, query_specific_interface);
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

// A type whose objects have to be transferred.
struct TransferredPart {
  SemIR::TypeId type_id;
  TransferRole role;
  // Whether only a copy of its bytes can transfer the object.
  bool only_bytes = false;
  // Whether this is the base part of an object that is transferred.
  bool is_base = false;
};

// Adds the types that a class is made of to `worklist`. Returns false if an
// object of the class can't be transferred, whatever its parts are.
static auto AddTransferredPartsOfClass(
    Context& context, SemIR::LocId loc_id, SemIR::ClassType class_type,
    TransferredPart part, llvm::SmallVectorImpl<TransferredPart>& worklist)
    -> bool {
  if (!TryToCompleteType(context, part.type_id, loc_id)) {
    return false;
  }
  const auto& class_info = context.classes().Get(class_type.class_id);
  // The payload of a `choice` and the field of a union move only by their
  // bytes.
  // TODO: Move the payload that a `choice` holds.
  bool only_bytes =
      part.only_bytes || class_info.is_choice || class_info.is_union;

  const auto& scope = context.name_scopes().Get(class_info.scope_id);
  if (scope.is_cpp_scope()) {
    // C++ passes a class with `[[clang::trivial_abi]]` in registers although
    // its constructors can depend on the address, and calls a class trivially
    // copyable if it can only be assigned to. Accept neither.
    return IsTriviallyCopyableInCpp(context, scope) &&
           !context.types()
                .GetCompleteTypeInfo(part.type_id)
                .object_layout.has_nontrivial_move;
  }

  if (class_info.is_choice) {
    llvm::SmallVector<SemIR::TypeId> type_ids;
    if (!AppendChoiceParts(context, class_type, ChoiceParts::All, type_ids)) {
      return false;
    }
    for (auto type_id : type_ids) {
      worklist.push_back({.type_id = type_id,
                          .role = TransferRole::Complete,
                          .only_bytes = only_bytes});
    }
    return true;
  }

  // A reference to an object of the adapted type can be converted to one to the
  // adapter, so the adapter has the same role.
  if (auto adapted_type_id =
          class_info.GetAdaptedType(context.sem_ir(), class_type.specific_id);
      adapted_type_id.has_value()) {
    part.type_id = adapted_type_id;
    worklist.push_back(part);
    return true;
  }

  if (class_info.inheritance_kind == SemIR::Class::InheritanceKind::Final) {
    part.role = TransferRole::Complete;
  }
  if (part.role == TransferRole::Any && class_info.is_dynamic && only_bytes) {
    // The bytes include the vptr, which belongs to the enclosing object.
    return false;
  }
  for (const auto& field : class_info.GetStructTypeFields(
           context.sem_ir(), class_type.specific_id)) {
    bool is_base = field.name_id == SemIR::NameId::Base;
    worklist.push_back(
        {.type_id = context.types().GetTypeIdForTypeInstId(field.type_inst_id),
         .role = is_base ? part.role : TransferRole::Complete,
         .only_bytes = only_bytes,
         .is_base = is_base});
  }
  return true;
}

auto CanTransferBytes(Context& context, SemIR::LocId loc_id,
                      SemIR::TypeId self_type_id, TransferRole role) -> bool {
  llvm::SmallVector<TransferredPart> worklist = {
      {.type_id = self_type_id, .role = role, .only_bytes = true}};
  while (!worklist.empty()) {
    auto part = worklist.pop_back_val();
    auto inst = context.types().GetAsInst(part.type_id);
    CARBON_KIND_SWITCH(inst) {
      case CARBON_KIND(SemIR::ArrayType array_type): {
        if (context.sem_ir().GetZExtIntValue(array_type.bound_id) == 0) {
          continue;
        }
        break;
      }
      case CARBON_KIND(SemIR::ClassType class_type): {
        if (!AddTransferredPartsOfClass(context, loc_id, class_type, part,
                                        worklist)) {
          return false;
        }
        continue;
      }
      case CARBON_KIND(SemIR::ConstType const_type): {
        // Nothing replaces a `const` object by itself, only as a part.
        if (part.role == TransferRole::Any) {
          return false;
        }
        part.type_id =
            context.types().GetTypeIdForTypeInstId(const_type.inner_id);
        worklist.push_back(part);
        continue;
      }
      case CARBON_KIND(SemIR::PartialType partial_type): {
        part.type_id =
            context.types().GetTypeIdForTypeInstId(partial_type.inner_id);
        worklist.push_back(part);
        continue;
      }
      case CARBON_KIND(SemIR::MaybeUnformedType maybe_unformed_type): {
        part.type_id = context.types().GetTypeIdForTypeInstId(
            maybe_unformed_type.inner_id);
        worklist.push_back(part);
        continue;
      }
      case SemIR::FloatType::Kind:
      case SemIR::IntType::Kind:
      case SemIR::PointerType::Kind:
        continue;
      default:
        break;
    }

    llvm::SmallVector<SemIR::TypeId> type_ids;
    if (AddPartsOfAggregate(context, part.type_id, type_ids)) {
      for (auto type_id : type_ids) {
        worklist.push_back({.type_id = type_id,
                            .role = TransferRole::Complete,
                            .only_bytes = true});
      }
      continue;
    }
    if (!context.types().GetConstantId(part.type_id).is_concrete() ||
        TryGetDestroyFormatFromKind(inst.kind()) != DestroyFormat::Trivial) {
      return false;
    }
  }
  return true;
}

// Returns whether copying the bytes of an object of the concrete type moves it.
static auto IsMovedByBytes(Context& context, SemIR::LocId loc_id,
                           SemIR::TypeId type_id, TransferRole role) -> bool {
  // Only the base part of an object has an abstract class, and no instruction
  // copies such a part as a whole. Its fields move one by one.
  if (SemIR::InitRepr::ForType(context.sem_ir(), type_id).kind ==
      SemIR::InitRepr::Abstract) {
    return false;
  }
  return CanTransferBytes(context, loc_id, type_id, role);
}

// Returns whether `type_id` is a `Core.Array`, whose elements a loop in `Core`
// moves.
static auto IsCoreArray(Context& context, SemIR::TypeId type_id) -> bool {
  auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
  if (!class_type) {
    return false;
  }
  auto adapted_type_id =
      context.classes()
          .Get(class_type->class_id)
          .GetAdaptedType(context.sem_ir(), class_type->specific_id);
  return adapted_type_id.has_value() &&
         context.types().Is<SemIR::ArrayType>(adapted_type_id);
}

// Returns whether the functions that `MakeTransferFunction` generates can move
// an object of the concrete type of `self`.
static auto CanMoveParts(Context& context, SemIR::LocId loc_id,
                         TransferredPart self) -> bool {
  llvm::SmallVector<TransferredPart> worklist = {self};
  while (!worklist.empty()) {
    auto part = worklist.pop_back_val();
    if (IsMovedByBytes(context, loc_id, part.type_id, part.role)) {
      continue;
    }
    auto inst = context.types().GetAsInst(part.type_id);
    if (auto class_type = inst.TryAs<SemIR::ClassType>()) {
      const auto& class_info = context.classes().Get(class_type->class_id);
      if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
        // TODO: Support a C++ base with virtual functions or virtual bases, and
        // a C++ object by itself that can be the base part of another one.
        if (part.role == TransferRole::Complete
                ? LookupCppMoveConstructor(context, part.type_id) == nullptr
                : !part.is_base || !CanReplaceCppBase(context, part.type_id)) {
          return false;
        }
        continue;
      }
      // TODO: Support a `choice`, which moves the payload that it holds.
      if (class_info.is_choice || class_info.is_union) {
        return false;
      }
      if (IsCoreArray(context, part.type_id)) {
        auto witnesses = LookupCoreImplWitness(
            context, loc_id, CoreIdentifier::CompleteMovableImpl, part.type_id);
        if (!witnesses.has_value() || witnesses.has_error_value()) {
          return false;
        }
        continue;
      }
      if (auto adapted_type_id = class_info.GetAdaptedType(
              context.sem_ir(), class_type->specific_id);
          adapted_type_id.has_value()) {
        part.type_id = adapted_type_id;
        worklist.push_back(part);
        continue;
      }
      // The parts are pushed in reverse, to look at them in order.
      for (const auto& field : llvm::reverse(
               ClassFieldsForDestruction(class_info.GetStructTypeFields(
                   context.sem_ir(), class_type->specific_id)))) {
        bool is_base = field.name_id == SemIR::NameId::Base;
        worklist.push_back(
            {.type_id =
                 context.types().GetTypeIdForTypeInstId(field.type_inst_id),
             .role = is_base ? TransferRole::Any : TransferRole::Complete,
             .is_base = is_base});
      }
      continue;
    }
    if (auto const_type = inst.TryAs<SemIR::ConstType>();
        const_type && part.role == TransferRole::Complete) {
      worklist.push_back({.type_id = context.types().GetTypeIdForTypeInstId(
                              const_type->inner_id),
                          .role = part.role});
      continue;
    }
    // The parts of a `partial` object move as those of a base do.
    if (auto partial_type = inst.TryAs<SemIR::PartialType>()) {
      part.type_id =
          context.types().GetTypeIdForTypeInstId(partial_type->inner_id);
      part.role = TransferRole::Any;
      worklist.push_back(part);
      continue;
    }
    if (!inst.IsOneOf<SemIR::StructType, SemIR::TupleType>()) {
      return false;
    }
    llvm::SmallVector<SemIR::TypeId> type_ids;
    AddPartsOfAggregate(context, part.type_id, type_ids);
    for (auto type_id : llvm::reverse(type_ids)) {
      worklist.push_back({.type_id = type_id, .role = TransferRole::Complete});
    }
  }
  return true;
}

// Returns whether the witness of `Core.Movable` for a concrete type, or for a
// part of a symbolic one, can transfer the object `part`.
//
// A checked generic with `T: Core.Movable` also has the proof for a `choice`
// that holds a `T`, which moves by its bytes. A `choice` accepts no payload
// with a nontrivial move, so each other type has to be one whose bytes move it.
// That leaves out a class with a C++ object that has a constructor for the
// move, but that C++ can pass in registers.
// TODO: Accept these too once a `choice` moves the payload that it holds.
static auto CanTransferInGeneric(Context& context, SemIR::LocId loc_id,
                                 TransferredPart part) -> bool {
  if (CanTransferBytes(context, loc_id, part.type_id, part.role)) {
    return true;
  }
  return TryToCompleteType(context, part.type_id, loc_id) &&
         (context.types()
              .GetCompleteTypeInfo(part.type_id)
              .object_layout.has_nontrivial_move ||
          CanTransferBytes(context, loc_id, part.type_id,
                           TransferRole::Complete)) &&
         CanMoveParts(context, loc_id, part);
}

// Returns whether an object of the symbolic type can be transferred into the
// place of any object that a reference to the type can designate, for each
// specific that its constraints allow (docs/design/moves.md). `movable` is the
// interface that says so in a constraint.
static auto CanTransferSymbolic(Context& context, SemIR::LocId loc_id,
                                SemIR::TypeId self_type_id,
                                SemIR::SpecificInterface movable) -> bool {
  llvm::SmallVector<TransferredPart> worklist = {
      {.type_id = self_type_id, .role = TransferRole::Any}};
  while (!worklist.empty()) {
    auto part = worklist.pop_back_val();
    auto const_id = context.types().GetConstantId(part.type_id);
    if (const_id.is_concrete()) {
      // In each specific, a base moves as the base of any object if the
      // enclosing object can't move by its bytes.
      if (part.only_bytes) {
        if (!CanTransferBytes(context, loc_id, part.type_id, part.role)) {
          return false;
        }
        continue;
      }
      if (part.is_base) {
        part.role = TransferRole::Any;
      }
      if (!CanTransferInGeneric(context, loc_id, part)) {
        return false;
      }
      continue;
    }
    // The constraints on the parameters can say that a part is movable. For the
    // type itself, impl lookup has looked at them.
    bool is_self = part.type_id == self_type_id;
    if (!is_self &&
        IsWitnessedByFacetInSelf(context, loc_id, const_id, movable)) {
      continue;
    }
    if (CanTransferBytes(context, loc_id, part.type_id, part.role)) {
      continue;
    }

    auto inst = context.types().GetAsInst(part.type_id);
    CARBON_KIND_SWITCH(inst) {
      case CARBON_KIND(SemIR::ClassType class_type): {
        if (!AddTransferredPartsOfClass(context, loc_id, class_type, part,
                                        worklist)) {
          return false;
        }
        continue;
      }
      case CARBON_KIND(SemIR::ConstType const_type): {
        if (part.role == TransferRole::Any) {
          return false;
        }
        part.type_id =
            context.types().GetTypeIdForTypeInstId(const_type.inner_id);
        worklist.push_back(part);
        continue;
      }
      case CARBON_KIND(SemIR::PartialType partial_type): {
        part.type_id =
            context.types().GetTypeIdForTypeInstId(partial_type.inner_id);
        if (!part.only_bytes) {
          part.role = TransferRole::Any;
        }
        worklist.push_back(part);
        continue;
      }
      case SemIR::MaybeUnformedType::Kind:
        // The storage can be empty, so only its bytes can move.
        return false;
      case CARBON_KIND(SemIR::PackType pack_type): {
        part.type_id = GetPackElementType(context, loc_id, pack_type);
        part.role = TransferRole::Complete;
        worklist.push_back(part);
        continue;
      }
      default:
        break;
    }

    llvm::SmallVector<SemIR::TypeId> type_ids;
    if (AddPartsOfAggregate(context, part.type_id, type_ids)) {
      for (auto type_id : type_ids) {
        worklist.push_back({.type_id = type_id,
                            .role = TransferRole::Complete,
                            .only_bytes = part.only_bytes});
      }
      continue;
    }

    // Only a constraint can say something about any other symbolic type.
    if (is_self) {
      return false;
    }
    auto witnesses_id = LookupImplWitness(
        context, loc_id, const_id,
        GetInterfaceType(context, movable.interface_id, movable.specific_id)
            .AsConstantId(),
        /*diagnose=*/false);
    if (!witnesses_id.has_value() || witnesses_id.has_error_value()) {
      return false;
    }
  }
  return true;
}

auto IsMovedByParts(Context& context, SemIR::LocId loc_id,
                    SemIR::TypeId type_id) -> bool {
  if (!type_id.is_concrete() || !TryToCompleteType(context, type_id, loc_id) ||
      SemIR::InitRepr::ForType(context.sem_ir(), type_id).kind !=
          SemIR::InitRepr::InPlace ||
      IsMovedByBytes(context, loc_id, type_id, TransferRole::Any) ||
      // A minimal `Core` can lack the interfaces.
      !TryLookupNameInCore(context, loc_id, CoreIdentifier::MovableImpl)
           .has_value() ||
      !TryLookupNameInCore(context, loc_id, CoreIdentifier::CompleteMovableImpl)
           .has_value() ||
      !CanMoveParts(context, loc_id,
                    {.type_id = type_id, .role = TransferRole::Any})) {
    return false;
  }
  // The old value has to be destroyed.
  return llvm::all_of(
      std::array{CoreIdentifier::SubobjectDestroy, CoreIdentifier::DestroyImpl},
      [&](CoreIdentifier name) {
        auto witnesses = LookupCoreImplWitness(context, loc_id, name, type_id);
        return witnesses.has_value() && !witnesses.has_error_value();
      });
}

namespace {
// A part that `BuildTransferOfParts` still has to look at.
struct MovedPart {
  // The objects that hold the part, or the objects to move themselves if
  // neither `field_name_id` nor `element_type_id` has a value. There is no
  // destination if the part was moved already.
  SemIR::InstId dest_id;
  SemIR::InstId source_id;
  TransferRole role;
  // The field of a class.
  SemIR::NameId field_name_id = SemIR::NameId::None;
  // The element of a struct or tuple.
  SemIR::TypeId element_type_id = SemIR::TypeId::None;
  int32_t element_index = 0;
};
}  // namespace

// Adds the access to `part` in `object_id`, which holds it.
static auto AccessMovedPart(Context& context, SemIR::LocId loc_id,
                            const MovedPart& part, SemIR::InstId object_id)
    -> SemIR::InstId {
  if (!object_id.has_value()) {
    return SemIR::InstId::None;
  }
  if (part.field_name_id.has_value()) {
    return PerformMemberAccess(context, loc_id, object_id, part.field_name_id);
  }
  if (!part.element_type_id.has_value()) {
    return object_id;
  }
  auto index = SemIR::ElementIndex(part.element_index);
  if (context.types().Is<SemIR::TupleType>(
          context.insts().Get(object_id).type_id())) {
    return AddInst<SemIR::TupleAccess>(context, loc_id,
                                       {.type_id = part.element_type_id,
                                        .tuple_id = object_id,
                                        .index = index});
  }
  return AddInst<SemIR::StructAccess>(context, loc_id,
                                      {.type_id = part.element_type_id,
                                       .struct_id = object_id,
                                       .index = index});
}

// Adds the moves of the parts of `source_id` to `dest_id`, or, without a
// `dest_id`, the destruction of the C++ objects that these moves left behind.
static auto BuildTransferOfParts(Context& context, SemIR::LocId loc_id,
                                 SemIR::InstId dest_id, SemIR::InstId source_id,
                                 TransferRole role) -> void {
  auto access_context = llvm::SaveAndRestore(
      context.access_context(), SemIR::NameScopeId::AllowHighestAccessLevel);
  // The C++ objects that a constructor moved from, and arrays of parts with
  // such objects.
  llvm::SmallVector<SemIR::InstId> moved_from;
  // The parts are pushed in reverse, to move them in the order of their
  // declaration.
  llvm::SmallVector<MovedPart> worklist = {
      {.dest_id = dest_id, .source_id = source_id, .role = role}};
  while (!worklist.empty()) {
    auto part = worklist.pop_back_val();
    auto part_dest_id = AccessMovedPart(context, loc_id, part, part.dest_id);
    auto part_source_id =
        AccessMovedPart(context, loc_id, part, part.source_id);
    auto type_id = context.insts().Get(part_source_id).type_id();
    if (IsMovedByBytes(context, loc_id, type_id, part.role)) {
      if (!part_dest_id.has_value()) {
        continue;
      }
      if (SemIR::IsAssignedThroughTemporary(context.sem_ir(), type_id)) {
        AddInst<SemIR::FinishAssign>(
            context, loc_id,
            {.lhs_id = part_dest_id, .storage_id = part_source_id});
      } else {
        auto value_id = ConvertToValueExpr(context, part_source_id);
        AddInst<SemIR::Assign>(context, loc_id,
                               {.lhs_id = part_dest_id, .rhs_id = value_id});
      }
      continue;
    }

    // Adds the same part as an object of another type with its layout.
    auto push_as = [&](SemIR::TypeId compatible_type_id) {
      auto as_compatible = [&](SemIR::InstId id) {
        if (!id.has_value()) {
          return id;
        }
        return AddInst<SemIR::AsCompatible>(
            context, loc_id, {.type_id = compatible_type_id, .source_id = id});
      };
      auto compatible_dest_id = as_compatible(part_dest_id);
      worklist.push_back({.dest_id = compatible_dest_id,
                          .source_id = as_compatible(part_source_id),
                          .role = part.role});
    };

    auto inst = context.types().GetAsInst(type_id);
    if (auto const_type = inst.TryAs<SemIR::ConstType>()) {
      push_as(context.types().GetTypeIdForTypeInstId(const_type->inner_id));
      continue;
    }
    if (auto partial_type = inst.TryAs<SemIR::PartialType>()) {
      part.role = TransferRole::Any;
      push_as(context.types().GetTypeIdForTypeInstId(partial_type->inner_id));
      continue;
    }
    if (auto class_type = inst.TryAs<SemIR::ClassType>()) {
      const auto& class_info = context.classes().Get(class_type->class_id);
      if (IsCoreArray(context, type_id)) {
        if (part_dest_id.has_value()) {
          BuildBinaryOperator(
              context, loc_id,
              {.interface_name = CoreIdentifier::CompleteMovableImpl,
               .op_name = CoreIdentifier::MoveTo},
              part_source_id, part_dest_id);
        } else {
          moved_from.push_back(part_source_id);
        }
        continue;
      }
      if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
        if (!part_dest_id.has_value()) {
          moved_from.push_back(part_source_id);
          continue;
        }
        auto call_id = PerformCall(
            context, loc_id, ImportCppMoveConstructor(context, loc_id, type_id),
            {part_source_id}, /*is_desugared=*/true);
        auto init_id =
            InitializeExisting(context, loc_id, part_dest_id, call_id);
        AddInst<SemIR::Assign>(context, loc_id,
                               {.lhs_id = part_dest_id, .rhs_id = init_id});
        continue;
      }
      if (auto adapted_type_id = class_info.GetAdaptedType(
              context.sem_ir(), class_type->specific_id);
          adapted_type_id.has_value()) {
        push_as(adapted_type_id);
        continue;
      }
      // The destination keeps its vptr, which is that of its dynamic type.
      for (const auto& field : llvm::reverse(
               ClassFieldsForDestruction(class_info.GetStructTypeFields(
                   context.sem_ir(), class_type->specific_id)))) {
        worklist.push_back({.dest_id = part_dest_id,
                            .source_id = part_source_id,
                            .role = field.name_id == SemIR::NameId::Base
                                        ? TransferRole::Any
                                        : TransferRole::Complete,
                            .field_name_id = field.name_id});
      }
      continue;
    }

    llvm::SmallVector<SemIR::TypeId> type_ids;
    AddPartsOfAggregate(context, type_id, type_ids);
    for (auto i = static_cast<int32_t>(type_ids.size()) - 1; i >= 0; --i) {
      worklist.push_back({.dest_id = part_dest_id,
                          .source_id = part_source_id,
                          .role = TransferRole::Complete,
                          .element_type_id = type_ids[i],
                          .element_index = i});
    }
  }

  for (auto object_id : llvm::reverse(moved_from)) {
    if (IsCoreArray(context, context.insts().Get(object_id).type_id())) {
      BuildUnaryOperator(context, loc_id,
                         {.interface_name = CoreIdentifier::CompleteMovableImpl,
                          .op_name = CoreIdentifier::EndSource},
                         object_id);
    } else {
      BuildSelfDestructCall(context, object_id);
    }
  }
}

// Returns whether an unformed object of the concrete type holds a complete
// object with a virtual table pointer that `StoreVtablePtr` might have to
// store. Raw storage, a `choice` and a union hold none before something is
// stored in them, and the pointer in a `partial` object is never valid.
static auto HoldsVtablePtr(Context& context, SemIR::TypeId self_type_id)
    -> bool {
  llvm::SmallVector<SemIR::TypeId> worklist = {self_type_id};
  while (!worklist.empty()) {
    auto type_id = worklist.pop_back_val();
    auto inst = context.types().GetAsInst(type_id);
    if (inst.IsOneOf<SemIR::MaybeUnformedType, SemIR::PartialType>()) {
      continue;
    }
    auto class_type = inst.TryAs<SemIR::ClassType>();
    if (!class_type) {
      AddPartsOfAggregate(context, type_id, worklist);
      continue;
    }
    const auto& class_info = context.classes().Get(class_type->class_id);
    if (class_info.is_choice || class_info.is_union ||
        context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
      continue;
    }
    if (auto adapted_type_id = class_info.GetAdaptedType(
            context.sem_ir(), class_type->specific_id);
        adapted_type_id.has_value()) {
      worklist.push_back(adapted_type_id);
      continue;
    }
    if (class_info.vtable_decl_id.has_value()) {
      return true;
    }
    for (const auto& field : class_info.GetStructTypeFields(
             context.sem_ir(), class_type->specific_id)) {
      worklist.push_back(
          context.types().GetTypeIdForTypeInstId(field.type_inst_id));
    }
  }
  return false;
}

// Adds the stores of the virtual table pointers in the unformed object
// `self_id`, for which `HoldsVtablePtr` is true.
static auto BuildVtablePtrInit(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId self_id) -> void {
  auto access_context = llvm::SaveAndRestore(
      context.access_context(), SemIR::NameScopeId::AllowHighestAccessLevel);
  // A part with the role `Any` is a base, which has the pointer of the object
  // that it is a part of.
  llvm::SmallVector<MovedPart> worklist = {{.dest_id = SemIR::InstId::None,
                                            .source_id = self_id,
                                            .role = TransferRole::Complete}};
  while (!worklist.empty()) {
    auto part = worklist.pop_back_val();
    auto object_id = AccessMovedPart(context, loc_id, part, part.source_id);
    auto type_id = context.insts().Get(object_id).type_id();
    auto push = [&](const MovedPart& inner, SemIR::TypeId inner_type_id) {
      if (HoldsVtablePtr(context, inner_type_id)) {
        worklist.push_back(inner);
      }
    };
    auto push_as = [&](SemIR::TypeId compatible_type_id) {
      auto compatible_id = AddInst<SemIR::AsCompatible>(
          context, loc_id,
          {.type_id = compatible_type_id, .source_id = object_id});
      push({.dest_id = SemIR::InstId::None,
            .source_id = compatible_id,
            .role = part.role},
           compatible_type_id);
    };

    auto inst = context.types().GetAsInst(type_id);
    if (auto const_type = inst.TryAs<SemIR::ConstType>()) {
      push_as(context.types().GetTypeIdForTypeInstId(const_type->inner_id));
      continue;
    }
    if (auto class_type = inst.TryAs<SemIR::ClassType>()) {
      if (IsCoreArray(context, type_id)) {
        BuildUnaryOperator(context, loc_id,
                           {.interface_name = CoreIdentifier::VtablePtrInit},
                           object_id);
        continue;
      }
      const auto& class_info = context.classes().Get(class_type->class_id);
      if (auto adapted_type_id = class_info.GetAdaptedType(
              context.sem_ir(), class_type->specific_id);
          adapted_type_id.has_value()) {
        push_as(adapted_type_id);
        continue;
      }
      // This copies the fields because the stores can add types and classes.
      llvm::SmallVector<SemIR::StructTypeField> fields(
          ClassFieldsForDestruction(class_info.GetStructTypeFields(
              context.sem_ir(), class_type->specific_id)));
      if (part.role == TransferRole::Complete) {
        StoreVtablePtr(context, loc_id, object_id);
      }
      for (const auto& field : fields) {
        push({.dest_id = SemIR::InstId::None,
              .source_id = object_id,
              .role = field.name_id == SemIR::NameId::Base
                          ? TransferRole::Any
                          : TransferRole::Complete,
              .field_name_id = field.name_id},
             context.types().GetTypeIdForTypeInstId(field.type_inst_id));
      }
      continue;
    }

    llvm::SmallVector<SemIR::TypeId> type_ids;
    AddPartsOfAggregate(context, type_id, type_ids);
    for (auto [i, element_type_id] : llvm::enumerate(type_ids)) {
      push({.dest_id = SemIR::InstId::None,
            .source_id = object_id,
            .role = TransferRole::Complete,
            .element_type_id = element_type_id,
            .element_index = static_cast<int32_t>(i)},
           element_type_id);
    }
  }
}

// Returns the function with the given name, `MoveTo` or `EndSource`, of the
// interface `movable` for a type that can be transferred in `role`. A builtin
// does its work if copying the bytes moves the value. This also makes the
// function `Op` of `Core.VtablePtrInit`.
static auto MakeTransferFunction(Context& context, SemIR::LocId loc_id,
                                 SemIR::TypeId self_type_id,
                                 SemIR::SpecificInterface movable,
                                 CoreIdentifier name, TransferRole role,
                                 bool moves_bytes) -> SemIR::InstId {
  bool is_move = name == CoreIdentifier::MoveTo;
  llvm::SmallVector<SemIR::TypeId, 1> param_type_ids;
  if (is_move) {
    param_type_ids.push_back(self_type_id);
  }
  auto name_id = context.core_identifiers().AddNameId(name);
  auto canonical_key =
      MakeGeneratedFunctionKey(context, movable, self_type_id, name_id);
  auto [decl_id, function_id] = TryGetGeneratedFunction(context, canonical_key);
  if (!decl_id.has_value()) {
    llvm::SmallVector<ParamPatternKind> param_kinds(param_type_ids.size(),
                                                    ParamPatternKind::Ref);
    std::tie(decl_id, function_id) = MakeGeneratedFunctionDecl(
        context, loc_id,
        {.parent_scope_id =
             context.interfaces().Get(movable.interface_id).scope_with_self_id,
         .name_id = name_id,
         .self_type_id = self_type_id,
         .self_kind = ParamPatternKind::Ref,
         .param_type_ids = param_type_ids,
         .param_kinds = param_kinds});
    auto builtin_kind = SemIR::BuiltinFunctionKind::None;
    if (moves_bytes) {
      builtin_kind = is_move ? SemIR::BuiltinFunctionKind::TransferObject
                             : SemIR::BuiltinFunctionKind::NoOp;
    } else {
      auto params = context.inst_blocks().Get(
          context.functions().Get(function_id).call_params_id);
      CARBON_CHECK(params.size() == 1 + param_type_ids.size());
      auto source_id = params[0];
      auto dest_id = is_move ? params[1] : SemIR::InstId::None;
      context.inst_block_stack().Push();
      StartFunctionDefinition(context, decl_id, function_id);
      if (name == CoreIdentifier::Op) {
        BuildVtablePtrInit(context, loc_id, source_id);
      } else {
        BuildTransferOfParts(context, loc_id, dest_id, source_id, role);
      }
      BuildReturnWithNoExpr(context, loc_id);
      FinishFunctionDefinition(context, function_id);
      context.inst_block_stack().Pop();
    }
    context.functions()
        .Get(function_id)
        .SetGenerated(context.generated_functions().Add(
            {.canonical_key = canonical_key,
             .function_id = function_id,
             .decl_id = decl_id,
             .builtin_function_kind = builtin_kind}));
  }
  return decl_id;
}

auto MoveObjectByParts(Context& context, SemIR::LocId loc_id,
                       SemIR::InstId dest_id, SemIR::InstId source_id) -> void {
  auto type_id = context.insts().Get(source_id).type_id();
  if (IsCoreArray(context, type_id)) {
    for (auto object_id : {dest_id, SemIR::InstId::None}) {
      BuildTransferOfParts(context, loc_id, object_id, source_id,
                           TransferRole::Complete);
    }
    return;
  }
  // `Core.Movable` doesn't accept each such type (`CanTransferInGeneric`), so
  // this calls the functions without a witness.
  SemIR::SpecificInterface movable = {
      .interface_id =
          GetCoreInterfaceId(context, loc_id, CoreIdentifier::MovableImpl),
      .specific_id = SemIR::SpecificId::None};
  auto call = [&](CoreIdentifier name, llvm::ArrayRef<SemIR::InstId> args) {
    auto function_decl_id =
        MakeTransferFunction(context, loc_id, type_id, movable, name,
                             TransferRole::Any, /*moves_bytes=*/false);
    auto callee_id = AddInst<SemIR::BoundMethod>(
        context, loc_id,
        {.type_id =
             GetSingletonType(context, SemIR::BoundMethodType::TypeInstId),
         .object_id = source_id,
         .function_decl_id = function_decl_id});
    PerformCall(context, loc_id, callee_id, args, /*is_desugared=*/true);
  };
  call(CoreIdentifier::MoveTo, {dest_id});
  call(CoreIdentifier::EndSource, {});
}

// Returns a custom witness for `Core.VtablePtrInit`, `InstId::None` if it isn't
// to be built, and `std::nullopt` if the type has nothing to store or is
// symbolic, or if the impl for arrays in `Core` does it.
static auto LookupVtablePtrInitWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  if (query_self_const_id.is_symbolic()) {
    return std::nullopt;
  }
  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  if (!TryToCompleteType(context, self_type_id, loc_id) ||
      IsCoreArray(context, self_type_id) ||
      !HoldsVtablePtr(context, self_type_id)) {
    return std::nullopt;
  }
  if (!build_witness) {
    return SemIR::InstId::None;
  }
  auto op_id = MakeTransferFunction(
      context, loc_id, self_type_id, query_specific_interface,
      CoreIdentifier::Op, TransferRole::Complete, /*moves_bytes=*/false);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {op_id});
}

// Returns a custom witness for `Core.CompleteMovableImpl`, `InstId::None` if it
// isn't to be built, and `std::nullopt` if the toolchain can't transfer a
// complete object of the type, or if the impl for arrays in `Core` does it.
static auto LookupCompleteMovableWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  // Only assignments to an object of a concrete type use this.
  if (query_self_const_id.is_symbolic()) {
    return std::nullopt;
  }
  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  if (!TryToCompleteType(context, self_type_id, loc_id)) {
    return std::nullopt;
  }
  bool moves_bytes =
      IsMovedByBytes(context, loc_id, self_type_id, TransferRole::Complete);
  if (!moves_bytes && (IsCoreArray(context, self_type_id) ||
                       !CanMoveParts(context, loc_id,
                                     {.type_id = self_type_id,
                                      .role = TransferRole::Complete}))) {
    return std::nullopt;
  }
  if (!build_witness) {
    return SemIR::InstId::None;
  }
  auto make = [&](CoreIdentifier name) {
    return MakeTransferFunction(context, loc_id, self_type_id,
                                query_specific_interface, name,
                                TransferRole::Complete, moves_bytes);
  };
  auto move_to_id = make(CoreIdentifier::MoveTo);
  auto end_source_id = make(CoreIdentifier::EndSource);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface,
                            {move_to_id, end_source_id});
}

// Returns a custom witness for `Core.Movable` if a value of `Self` can be
// destroyed and transferred into place, `InstId::None` if building the witness
// has to wait for a concrete type, and `std::nullopt` otherwise.
static auto LookupMovableWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface, bool build_witness)
    -> std::optional<SemIR::InstId> {
  // The transfer is checked first, so that an assignment to a type that can't
  // be transferred doesn't look for a destructor, which can fail for a class
  // that points to itself.
  auto self_type_id = GetFacetAccessType(
      context, context.constant_values().GetInstId(query_self_const_id));
  {
    // The lookups below can add instructions, which this discards.
    auto witness_prep =
        DestroyFormatWitnessContext::PrepareForLookup(context, loc_id);
    if (!witness_prep) {
      return std::nullopt;
    }
    if (query_self_const_id.is_symbolic()
            ? !CanTransferSymbolic(context, loc_id, self_type_id,
                                   query_specific_interface)
            : !CanTransferInGeneric(
                  context, loc_id,
                  {.type_id = self_type_id, .role = TransferRole::Any})) {
      return std::nullopt;
    }
    auto destroy_format = witness_prep->GetDestroyFormatForOneType(
        context, loc_id, context.types().GetTypeInstId(self_type_id));
    if (!destroy_format || *destroy_format == DestroyFormat::NoDestroy) {
      return std::nullopt;
    }
  }

  if (!build_witness || query_self_const_id.is_symbolic()) {
    return SemIR::InstId::None;
  }
  bool moves_bytes =
      CanTransferBytes(context, loc_id, self_type_id, TransferRole::Any);
  auto make = [&](CoreIdentifier name) {
    return MakeTransferFunction(context, loc_id, self_type_id,
                                query_specific_interface, name,
                                TransferRole::Any, moves_bytes);
  };
  auto move_to_id = make(CoreIdentifier::MoveTo);
  auto end_source_id = make(CoreIdentifier::EndSource);
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface,
                            {move_to_id, end_source_id});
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
  if (core_interface == SemIR::CoreInterface::DestroyImpl) {
    return true;
  }
  if (core_interface != SemIR::CoreInterface::Copy &&
      core_interface != SemIR::CoreInterface::EqWith) {
    return false;
  }
  auto self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  if (context.insts().Is<SemIR::StructType>(self_inst_id)) {
    return true;
  }
  if (core_interface != SemIR::CoreInterface::Copy) {
    return false;
  }
  const auto* class_info = TryGetQuerySelfClass(context, query_self_const_id);
  return class_info && class_info->is_choice;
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
    case SemIR::CoreInterface::EqWith:
      // Struct types are compared field-wise; every other self answers
      // nullopt.
      return LookupStructEqWithWitness(context, loc_id, query_self_const_id,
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
    case SemIR::CoreInterface::DestroyImpl:
      return LookupDefaultDestroyImplWitness(
          context, loc_id, query_self_const_id, query_specific_interface,
          build_witness);
    case SemIR::CoreInterface::TrivialDestroyImpl:
      return MakeTrivialDestroyWitness(context, loc_id, query_self_const_id,
                                       query_specific_interface, build_witness);
    case SemIR::CoreInterface::CompleteMovableImpl:
      return LookupCompleteMovableWitness(context, loc_id, query_self_const_id,
                                          query_specific_interface,
                                          build_witness);
    case SemIR::CoreInterface::MovableImpl:
      return LookupMovableWitness(context, loc_id, query_self_const_id,
                                  query_specific_interface, build_witness);
    case SemIR::CoreInterface::VtablePtrInit:
      return LookupVtablePtrInitWitness(context, loc_id, query_self_const_id,
                                        query_specific_interface,
                                        build_witness);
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
