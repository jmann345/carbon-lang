// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/type.h"

#include <algorithm>

#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/diagnostic.h"
#include "toolchain/sem_ir/declared_facet_type.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto ValidateIntType(Context& context, SemIR::LocId loc_id,
                     SemIR::IntType result) -> bool {
  auto bit_width =
      context.insts().TryGetAs<SemIR::IntValue>(result.bit_width_id);
  if (!bit_width) {
    // Symbolic bit width.
    return true;
  }
  const auto& bit_width_val = context.ints().Get(bit_width->int_id);
  if (bit_width_val.isZero() ||
      (context.types().IsSignedInt(bit_width->type_id) &&
       bit_width_val.isNegative())) {
    CARBON_DIAGNOSTIC(IntWidthNotPositive, Error,
                      "integer type width of {0} is not positive", TypedInt);
    context.emitter().Emit(
        loc_id, IntWidthNotPositive,
        {.type = bit_width->type_id, .value = bit_width_val});
    return false;
  }
  if (bit_width_val.ugt(IntStore::MaxIntWidth)) {
    CARBON_DIAGNOSTIC(IntWidthTooLarge, Error,
                      "integer type width of {0} is greater than the "
                      "maximum supported width of {1}",
                      TypedInt, int);
    context.emitter().Emit(loc_id, IntWidthTooLarge,
                           {.type = bit_width->type_id, .value = bit_width_val},
                           IntStore::MaxIntWidth);
    return false;
  }
  return true;
}

auto ValidateArrayType(Context& context, SemIR::LocId loc_id,
                       SemIR::ArrayType result) -> bool {
  auto int_bound = context.insts().TryGetAs<SemIR::IntValue>(result.bound_id);
  if (!int_bound) {
    // Symbolic or erroneous bound.
    return result.bound_id != SemIR::ErrorInst::InstId;
  }

  // TODO: We should check that the size of the resulting array type
  // fits in 64 bits, not just that the bound does. Should we use a
  // 32-bit limit for 32-bit targets?
  const auto& bound_val = context.ints().Get(int_bound->int_id);
  if (context.types().IsSignedInt(int_bound->type_id) &&
      bound_val.isNegative()) {
    CARBON_DIAGNOSTIC(ArrayBoundNegative, Error,
                      "array bound of {0} is negative", TypedInt);
    context.emitter().Emit(loc_id, ArrayBoundNegative,
                           {.type = int_bound->type_id, .value = bound_val});
    return false;
  }
  if (bound_val.getActiveBits() > 64) {
    CARBON_DIAGNOSTIC(ArrayBoundTooLarge, Error,
                      "array bound of {0} is too large", TypedInt);
    context.emitter().Emit(loc_id, ArrayBoundTooLarge,
                           {.type = int_bound->type_id, .value = bound_val});
    return false;
  }
  return true;
}

auto ValidateFloatTypeAndSetKind(Context& context, SemIR::LocId loc_id,
                                 SemIR::FloatType& result) -> bool {
  // Get the bit width value.
  auto bit_width_inst =
      context.insts().TryGetAs<SemIR::IntValue>(result.bit_width_id);
  if (!bit_width_inst) {
    // Symbolic bit width. Defer checking until we have a concrete value.
    return true;
  }
  auto bit_width = context.ints().Get(bit_width_inst->int_id);

  // If no kind is specified, infer kind from width.
  if (!result.float_kind.has_value()) {
    switch (bit_width.getLimitedValue()) {
      case 16:
        result.float_kind = SemIR::FloatKind::Binary16;
        break;
      case 32:
        result.float_kind = SemIR::FloatKind::Binary32;
        break;
      case 64:
        result.float_kind = SemIR::FloatKind::Binary64;
        break;
      case 128:
        result.float_kind = SemIR::FloatKind::Binary128;
        break;
      default:
        CARBON_DIAGNOSTIC(CompileTimeFloatBitWidth, Error,
                          "unsupported floating-point bit width {0}", TypedInt);
        context.emitter().Emit(loc_id, CompileTimeFloatBitWidth,
                               TypedInt(bit_width_inst->type_id, bit_width));
        return false;
    }
  }

  if (llvm::APFloat::semanticsSizeInBits(result.float_kind.Semantics()) !=
      bit_width) {
    // This can't currently happen because we don't provide any way to set the
    // float kind other than through the bit width.
    // TODO: Add a float_type.make builtin that takes a float kind, and add a
    // diagnostic here if the size is wrong.
    context.TODO(loc_id, "wrong size for float type");
    return false;
  }

  // TODO: Diagnose if the floating-point type is not supported on this target?

  return true;
}

// Gets or forms a type_id for a type, given the instruction kind and arguments.
template <typename InstT, typename... EachArgT>
static auto GetTypeImpl(Context& context, EachArgT... each_arg)
    -> SemIR::TypeId {
  InstT inst = {SemIR::TypeType::TypeId, each_arg...};
  return context.types().GetTypeIdForTypeConstantId(TryEvalInst(context, inst));
}

// Gets or forms a type_id for a type, given the instruction kind and arguments,
// and completes the type. This should only be used when type completion cannot
// fail.
template <typename InstT, typename... EachArgT>
static auto GetCompleteTypeImpl(Context& context, EachArgT... each_arg)
    -> SemIR::TypeId {
  auto type_id = GetTypeImpl<InstT>(context, each_arg...);
  CompleteTypeOrCheckFail(context, type_id);
  return type_id;
}

auto GetPackType(Context& context, SemIR::InstId element_id,
                 SemIR::InstId arity_id) -> SemIR::TypeId {
  return GetTypeImpl<SemIR::PackType>(context, element_id, arity_id);
}

auto IsHeterogeneousPackType(Context& context, SemIR::PackType pack_type)
    -> bool {
  return context.types().Is<SemIR::PackType>(
      context.insts().Get(pack_type.element_id).type_id());
}

auto GetEachNameTypePack(Context& context, SemIR::TypeInstId type_inst_id)
    -> std::optional<std::pair<SemIR::InstId, SemIR::InstId>> {
  auto inst_id = context.constant_values().GetConstantInstId(type_inst_id);
  if (!inst_id.has_value()) {
    return std::nullopt;
  }
  if (auto access = context.insts().TryGetAs<SemIR::FacetAccessType>(inst_id)) {
    inst_id = context.constant_values().GetConstantInstId(
        access->facet_value_inst_id);
  }
  auto element = context.insts().TryGetAs<SemIR::PackElement>(inst_id);
  if (!element ||
      !context.insts().Is<SemIR::PackIndex>(
          context.constant_values().GetConstantInstId(element->index_id))) {
    return std::nullopt;
  }
  auto pack_id = context.constant_values().GetConstantInstId(element->pack_id);
  auto pack_type = context.types().TryGetAs<SemIR::PackType>(
      context.insts().Get(pack_id).type_id());
  if (!pack_type) {
    return std::nullopt;
  }
  return std::pair{pack_id, pack_type->arity_id};
}

auto GetPackTypeForElementType(Context& context,
                               SemIR::TypeInstId element_type_inst_id,
                               SemIR::InstId arity_id) -> SemIR::TypeId {
  if (auto each_pack = GetEachNameTypePack(context, element_type_inst_id)) {
    return GetPackType(context, each_pack->first, each_pack->second);
  }
  return GetPackType(context, element_type_inst_id, arity_id);
}

auto GetPackElementType(Context& context, SemIR::LocId loc_id,
                        SemIR::PackType pack_type) -> SemIR::TypeId {
  auto element_type_id = context.insts().Get(pack_type.element_id).type_id();
  auto element_pack_type =
      context.types().TryGetAs<SemIR::PackType>(element_type_id);
  if (!element_pack_type) {
    return context.types().GetTypeIdForTypeInstId(
        context.constant_values().GetConstantTypeInstId(
            SemIR::TypeInstId::UnsafeMake(pack_type.element_id)));
  }
  // The element's type is the each-name of the pack of types: the pack's
  // element at the pack index, as a type.
  auto index_id = AddInst<SemIR::PackIndex>(
      context, loc_id,
      {.type_id =
           GetSingletonType(context, SemIR::IntLiteralType::TypeInstId)});
  auto element_id = AddInst<SemIR::PackElement>(
      context, loc_id,
      {.type_id = context.types().GetTypeIdForTypeInstId(
           context.constant_values().GetConstantTypeInstId(
               element_pack_type->element_id.has_value()
                   ? SemIR::TypeInstId::UnsafeMake(
                         element_pack_type->element_id)
                   : SemIR::TypeInstId::None)),
       .pack_id = pack_type.element_id,
       .index_id = index_id});
  return ExprAsType(context, loc_id, element_id).type_id;
}

auto GetPackElementTypeId(Context& context, SemIR::PackType pack_type,
                          uint64_t index) -> SemIR::TypeId {
  if (auto pack_value =
          context.insts().TryGetAs<SemIR::PackValue>(pack_type.element_id)) {
    auto element_id = context.inst_blocks().Get(pack_value->elements_id)[index];
    auto element_type_id = context.insts().Get(element_id).type_id();
    if (element_type_id != SemIR::TypeType::TypeId &&
        element_type_id != SemIR::ErrorInst::TypeId &&
        !context.insts().Is<SemIR::FacetValue>(element_id)) {
      return GetFacetAccessType(context, element_id);
    }
  }
  return SemIR::GetPackElementTypeId(context.sem_ir(), pack_type, index);
}

auto GetStructType(Context& context, SemIR::StructTypeFieldsId fields_id,
                   SemIR::ElementIndex base_index) -> SemIR::TypeId {
  return GetTypeImpl<SemIR::StructType>(context, fields_id, base_index);
}

auto GetTupleType(Context& context, llvm::ArrayRef<SemIR::InstId> type_inst_ids)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::TupleType>(
      context, context.inst_blocks().AddCanonical(type_inst_ids));
}

auto GetAssociatedEntityType(Context& context, SemIR::InterfaceId interface_id,
                             SemIR::SpecificId interface_specific_id)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::AssociatedEntityType>(context, interface_id,
                                                  interface_specific_id);
}

auto GetConstType(Context& context, SemIR::TypeInstId inner_type_id)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::ConstType>(context, inner_type_id);
}

auto GetTypeComponent(Context& context, SemIR::InstId form_inst_id)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::TypeComponentOf>(context, form_inst_id);
}

auto GetQualifiedType(Context& context, SemIR::TypeId type_id,
                      SemIR::TypeQualifiers quals) -> SemIR::TypeId {
  // `partial` applies to a class, so it is inside the other qualifiers.
  if (quals.HasAnyOf(SemIR::TypeQualifiers::Partial)) {
    type_id = GetTypeImpl<SemIR::PartialType>(
        context, context.types().GetTypeInstId(type_id));
    quals.Remove(SemIR::TypeQualifiers::Partial);
  }
  if (quals.HasAnyOf(SemIR::TypeQualifiers::Const)) {
    type_id = GetConstType(context, context.types().GetTypeInstId(type_id));
    quals.Remove(SemIR::TypeQualifiers::Const);
  }
  if (quals.HasAnyOf(SemIR::TypeQualifiers::MaybeUnformed)) {
    type_id = GetTypeImpl<SemIR::MaybeUnformedType>(
        context, context.types().GetTypeInstId(type_id));
    quals.Remove(SemIR::TypeQualifiers::MaybeUnformed);
  }
  CARBON_CHECK(quals == SemIR::TypeQualifiers::None);
  return type_id;
}

auto IsTypeOfUnknownKind(Context& context, SemIR::TypeId type_id) -> bool {
  auto kind = context.types().GetAsInst(type_id).kind();
  return kind == SemIR::FacetAccessType::Kind ||
         kind.is_type() == SemIR::InstIsType::Maybe;
}

auto GetSingletonType(Context& context, SemIR::TypeInstId singleton_id)
    -> SemIR::TypeId {
  CARBON_CHECK(SemIR::IsSingletonInstId(singleton_id));
  auto type_id = context.types().GetTypeIdForTypeInstId(singleton_id);
  // To keep client code simpler, complete builtin types before returning them.
  CompleteTypeOrCheckFail(context, type_id);
  return type_id;
}

auto GetClassType(Context& context, SemIR::ClassId class_id,
                  SemIR::SpecificId specific_id) -> SemIR::TypeId {
  return GetTypeImpl<SemIR::ClassType>(context, class_id, specific_id);
}

auto GetCppFunctionPointerType(Context& context,
                               SemIR::ClangFunctionPointerTypeId clang_type_id)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::CppFunctionPointerType>(context, clang_type_id);
}

auto GetCppOverloadSetType(Context& context,
                           SemIR::CppOverloadSetId overload_set_id,
                           SemIR::SpecificId specific_id) -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::CppOverloadSetType>(
      context, overload_set_id, specific_id);
}

auto GetOverloadSetType(Context& context, SemIR::OverloadSetId overload_set_id,
                        SemIR::SpecificId specific_id) -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::OverloadSetType>(context, overload_set_id,
                                                     specific_id);
}

auto GetStructuralRequirementType(Context& context,
                                  SemIR::FunctionId function_id,
                                  SemIR::SpecificId specific_id)
    -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::StructuralRequirementType>(
      context, function_id, specific_id);
}

auto GetCppTemplateNameType(Context& context, SemIR::EntityNameId name_id,
                            SemIR::ClangDeclId decl_id) -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::CppTemplateNameType>(context, name_id,
                                                         decl_id);
}

auto GetFunctionType(Context& context, SemIR::FunctionId fn_id,
                     SemIR::SpecificId specific_id) -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::FunctionType>(context, fn_id, specific_id);
}

auto GetFunctionTypeWithSelfType(Context& context,
                                 SemIR::TypeInstId interface_function_type_id,
                                 SemIR::InstId self_id) -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::FunctionTypeWithSelfType>(
      context, interface_function_type_id, self_id);
}

auto GetParameterizedClassType(Context& context, SemIR::ClassId class_id,
                               SemIR::SpecificId enclosing_specific_id)
    -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::ParameterizedClassType>(
      context, class_id, enclosing_specific_id);
}

auto GetGenericInterfaceType(Context& context, SemIR::InterfaceId interface_id,
                             SemIR::SpecificId enclosing_specific_id)
    -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::GenericInterfaceType>(
      context, interface_id, enclosing_specific_id);
}

auto GetGenericNamedConstraintType(Context& context,
                                   SemIR::NamedConstraintId named_constraint_id,
                                   SemIR::SpecificId enclosing_specific_id)
    -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::GenericNamedConstraintType>(
      context, named_constraint_id, enclosing_specific_id);
}

auto GetInterfaceType(Context& context, SemIR::InterfaceId interface_id,
                      SemIR::SpecificId specific_id) -> SemIR::TypeId {
  return GetTypeImpl<SemIR::FacetType>(
      context, FacetTypeFromInterface(context, interface_id, specific_id)
                   .declared_facet_type_id);
}

auto GetNamedConstraintType(Context& context,
                            SemIR::NamedConstraintId named_constraint_id,
                            SemIR::SpecificId specific_id) -> SemIR::TypeId {
  return GetTypeImpl<SemIR::FacetType>(
      context,
      FacetTypeFromNamedConstraint(context, named_constraint_id, specific_id)
          .declared_facet_type_id);
}

auto GetFacetType(Context& context,
                  const SemIR::DeclaredFacetType& declared_facet_type)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::FacetType>(
      context, context.declared_facet_types().Add(declared_facet_type));
}

auto GetFacetAccessType(Context& context, SemIR::InstId facet_value_inst_id)
    -> SemIR::TypeId {
  return GetTypeImpl<SemIR::FacetAccessType>(context, facet_value_inst_id);
}

auto GetPointerType(Context& context, SemIR::TypeInstId pointee_type_id)
    -> SemIR::TypeId {
  return GetCompleteTypeImpl<SemIR::PointerType>(context, pointee_type_id);
}

auto TryGetAsArrayType(Context& context, SemIR::LocId loc_id,
                       SemIR::TypeId type_id)
    -> std::optional<SemIR::ArrayType> {
  if (auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
      class_type &&
      SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), *class_type).kind ==
          SemIR::RecognizedTypeInfo::Array) {
    // Resolve the definition of the specific class so we can determine which
    // type is being adapted.
    ResolveSpecificDefinition(context, loc_id, class_type->specific_id);
    type_id = context.types().GetAdaptedType(type_id);
  }
  return context.types().TryGetAs<SemIR::ArrayType>(type_id);
}

auto GetPatternType(Context& context, SemIR::TypeId expected_type_id)
    -> SemIR::TypeId {
  CARBON_CHECK(!context.types().Is<SemIR::PatternType>(expected_type_id),
               "Type is already a pattern type");
  if (expected_type_id == SemIR::ErrorInst::TypeId) {
    return SemIR::ErrorInst::TypeId;
  }
  return GetTypeImpl<SemIR::PatternType>(
      context, context.types().GetTypeInstId(expected_type_id));
}

auto GetUnboundElementType(Context& context, SemIR::TypeInstId class_type_id,
                           SemIR::TypeInstId element_type_id) -> SemIR::TypeId {
  return GetTypeImpl<SemIR::UnboundElementType>(context, class_type_id,
                                                element_type_id);
}

auto GetCanonicalFacet(const SemIR::File& sem_ir, SemIR::InstId inst_id)
    -> SemIR::InstId {
  auto const_inst_id = sem_ir.constant_values().GetConstantInstId(inst_id);
  CARBON_DCHECK(const_inst_id.has_value());

  if (auto access =
          sem_ir.insts().TryGetAs<SemIR::FacetAccessType>(const_inst_id)) {
    return access->facet_value_inst_id;
  }

  return const_inst_id;
}

auto GetCanonicalFacet(const SemIR::File& sem_ir, SemIR::ConstantId const_id)
    -> SemIR::ConstantId {
  return sem_ir.constant_values().Get(
      GetCanonicalFacet(sem_ir, sem_ir.constant_values().GetInstId(const_id)));
}

auto TryGetCanonicalFacet(const SemIR::File& sem_ir, SemIR::InstId inst_id)
    -> SemIR::InstId {
  if (sem_ir.insts().Get(inst_id).type_id() != SemIR::TypeType::TypeId) {
    return SemIR::InstId::None;
  }

  auto const_inst_id = sem_ir.constant_values().GetConstantInstId(inst_id);
  if (!const_inst_id.has_value()) {
    return SemIR::InstId::None;
  }

  if (auto access =
          sem_ir.insts().TryGetAs<SemIR::FacetAccessType>(const_inst_id)) {
    return access->facet_value_inst_id;
  }

  return SemIR::InstId::None;
}

// Returns whether `type_id` is the pointer-niche `Core.Optional(T*)`, the type
// a nullable C++ `T*` imports as. It adapts `MaybeUnformed(T*)`, whose
// `MaybeUnformed` type qualifier stops the unqualify-then-adapt walk short of
// the pointer, so it is admitted by name, with the walk that strips qualifiers
// and adapters together required to reach a pointer; no other qualified adapter
// is admitted (`Cpp.nullptr_t` and `Core.MaybeUnformed(T)` are not).
static auto IsCoreOptionalOfPointer(Context& context, SemIR::TypeId type_id)
    -> bool {
  auto class_type = context.types().TryGetAs<SemIR::ClassType>(
      context.types().GetUnqualifiedType(type_id));
  if (!class_type || !class_type->specific_id.has_value()) {
    return false;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  if (class_info.is_choice ||
      !context.name_scopes().IsCorePackage(class_info.parent_scope_id) ||
      context.names().GetAsStringIfIdentifier(class_info.name_id) !=
          "Optional") {
    return false;
  }
  return context.types().Is<SemIR::PointerType>(
      context.types().GetTransitiveUnqualifiedAdaptedType(type_id).first);
}

auto IsPayloadFreeChoice(Context& context, SemIR::TypeId type_id) -> bool {
  auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
  if (!class_type) {
    return false;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  if (!class_info.is_choice || !class_info.is_complete()) {
    return false;
  }
  // A choice's object representation is a struct of its discriminant and,
  // only when an alternative has a payload, the payload region
  // (handle_choice.cpp).
  auto repr_type_id =
      class_info.GetObjectRepr(context.sem_ir(), class_type->specific_id);
  auto repr = context.types().TryGetAs<SemIR::StructType>(repr_type_id);
  return repr && context.struct_type_fields().Get(repr->fields_id).size() == 1;
}

auto GetChoicePayloadLayout(Context& context,
                            SemIR::StructTypeFieldsId fields_id)
    -> SemIR::CustomLayoutId {
  auto fields = context.struct_type_fields().Get(fields_id);
  // The tuples overlap at offset zero. A dependent region also has a
  // zero alignment, distinct from concrete zero-sized storage.
  llvm::SmallVector<SemIR::ObjectSize> layout(
      SemIR::CustomLayoutId::FirstFieldIndex + fields.size(),
      SemIR::ObjectSize::Zero());
  auto size = SemIR::ObjectSize::Zero();
  auto align = SemIR::ObjectSize::Bytes(1);
  for (auto field : fields) {
    auto type_id = context.types().GetTypeIdForTypeInstId(field.type_inst_id);
    if (type_id.is_symbolic()) {
      return context.custom_layouts().AddCanonical(layout);
    }
    auto tuple = context.types().GetCompleteTypeInfo(type_id).object_layout;
    CARBON_CHECK(tuple.has_value(), "Dependent layout for concrete field {0}",
                 context.types().GetAsInst(type_id));
    size = std::max(size, tuple.size);
    align = std::max(align, tuple.alignment);
  }
  layout[SemIR::CustomLayoutId::SizeIndex] = size.AlignedTo(align);
  layout[SemIR::CustomLayoutId::AlignIndex] = align;
  return context.custom_layouts().AddCanonical(layout);
}

auto CheckChoicePayloadOperations(Context& context, SemIR::LocId loc_id,
                                  SemIR::TypeId type_id)
    -> ChoicePayloadStatus {
  if (type_id == SemIR::ErrorInst::TypeId) {
    return ChoicePayloadStatus::Error;
  }
  for (auto name : {CoreIdentifier::Copy, CoreIdentifier::DestroyImpl,
                    CoreIdentifier::SubobjectDestroy}) {
    auto witnesses = LookupCoreImplWitness(context, loc_id, name, type_id);
    if (witnesses.has_error_value()) {
      return ChoicePayloadStatus::Error;
    }
    if (!witnesses.has_value()) {
      return ChoicePayloadStatus::NoCopyOrDestroy;
    }
  }
  if (context.types()
          .GetCompleteTypeInfo(type_id)
          .object_layout.has_nontrivial_move) {
    return ChoicePayloadStatus::NonTrivialMove;
  }
  return ChoicePayloadStatus::Admitted;
}

auto RequireChoicePayloadOperations(Context& context, SemIR::LocId loc_id,
                                    SemIR::TypeId type_id) -> bool {
  auto status = CheckChoicePayloadOperations(context, loc_id, type_id);
  if (status != ChoicePayloadStatus::Admitted &&
      status != ChoicePayloadStatus::Error) {
    CARBON_DIAGNOSTIC(ChoicePayloadNotSupportedInSpecific, Error,
                      "choice alternative payload type {0} must be "
                      "copyable, destructible and movable by copying "
                      "its bytes in this specific",
                      InstIdAsType);
    context.emitter().Emit(loc_id, ChoicePayloadNotSupportedInSpecific,
                           context.types().GetTypeInstId(type_id));
  }
  return status == ChoicePayloadStatus::Admitted;
}

auto HasRejectedChoiceLayout(Context& context, SemIR::SpecificId specific_id)
    -> bool {
  if (!context.specifics().HasError(specific_id)) {
    return false;
  }
  const auto& specific = context.specifics().Get(specific_id);
  if (!specific.definition_block_id.has_value()) {
    return false;
  }
  auto decl = context.insts().TryGetAsIfValid<SemIR::ClassDecl>(
      context.generics().Get(specific.generic_id).decl_id);
  if (!decl) {
    return false;
  }
  const auto& choice = context.classes().Get(decl->class_id);
  // The value block is visible during evaluation. An earlier error can
  // precede the witness, whose pending value is not an object representation.
  return choice.is_choice && choice.is_complete() &&
         SemIR::GetConstantValueInSpecific(context.sem_ir(), specific_id,
                                           choice.complete_type_witness_id) ==
             SemIR::ErrorInst::ConstantId;
}

auto ValidateChoicePayloads(Context& context, SemIR::InstId decl_id,
                            SemIR::ConstantId witness_id) -> bool {
  auto class_id = context.insts().GetAs<SemIR::ClassDecl>(decl_id).class_id;
  const auto& choice = context.classes().Get(class_id);
  auto loc_id = SemIR::LocId(choice.complete_type_witness_id);
  auto witness =
      context.constant_values().GetInstAs<SemIR::CompleteTypeWitness>(
          witness_id);
  auto repr_id =
      context.types().GetTypeIdForTypeInstId(witness.object_repr_type_inst_id);

  auto reject_unchecked = [&](SemIR::TypeId type_id) -> bool {
    CARBON_DIAGNOSTIC(ChoicePayloadNotTrivialInSpecific, Error,
                      "choice alternative payload type {0} is not "
                      "trivially copyable and destructible in this specific",
                      InstIdAsType);
    context.emitter().Emit(loc_id, ChoicePayloadNotTrivialInSpecific,
                           context.types().GetTypeInstId(type_id));
    return false;
  };

  // Retain the representation limits for deferred parameters, including
  // those in a nested choice. All admitted parts use the same operations.
  bool all_in_slice = true;
  llvm::SmallVector<SemIR::TypeId> unchecked_parts;
  for (const auto& alt : choice.choice_alternatives) {
    if (alt.payload_field_index < 0) {
      continue;
    }
    auto payload =
        GetChoicePayloadInfoForRepr(context, repr_id, alt.payload_field_index);
    CARBON_CHECK(payload, "Missing field in a concrete choice representation");
    auto tuple =
        context.types().GetAs<SemIR::TupleType>(payload->payload_tuple_type_id);
    auto parts = context.inst_blocks().Get(tuple.type_elements_id);
    CARBON_CHECK(parts.size() == alt.unchecked_parts.size());
    for (auto [i, part_id] : llvm::enumerate(parts)) {
      auto type_id = context.types().GetTypeIdForTypeInstId(part_id);
      bool in_slice = IsInSliceChoicePayloadType(context, type_id);
      if (alt.unchecked_parts[i]) {
        if (!in_slice) {
          return reject_unchecked(type_id);
        }
        unchecked_parts.push_back(type_id);
      }
      if (!in_slice) {
        all_in_slice = false;
        auto nested = FindNontrivialUncheckedPart(context, loc_id, type_id);
        if (nested.has_value()) {
          return reject_unchecked(nested);
        }
      }
      if (!RequireChoicePayloadOperations(context, loc_id, type_id)) {
        return false;
      }
    }
  }
  if (!all_in_slice) {
    for (auto type_id : unchecked_parts) {
      if (!IsTrivialUncheckedPart(context, loc_id, type_id)) {
        return reject_unchecked(type_id);
      }
    }
  }
  return true;
}

auto IsInSliceChoicePayloadType(Context& context, SemIR::TypeId type_id)
    -> bool {
  // The representation check expands tuples and structs and checks
  // each leaf. The zero-sized empty tuple `()` has no leaves; it is what
  // `Try`'s unit break type (`Core.ControlFlow(T, ())`) and
  // `Core.Result((), E)` spell.
  llvm::SmallVector<SemIR::TypeId> worklist = {type_id};
  while (!worklist.empty()) {
    auto leaf_type_id = worklist.pop_back_val();
    auto adapted_type_id = context.types().GetTransitiveAdaptedType(
        context.types().GetUnqualifiedType(leaf_type_id));
    auto inst = context.types().GetAsInst(adapted_type_id);
    if (auto tuple_type = inst.TryAs<SemIR::TupleType>()) {
      for (auto element_id :
           context.inst_blocks().Get(tuple_type->type_elements_id)) {
        worklist.push_back(context.types().GetTypeIdForTypeInstId(element_id));
      }
      continue;
    }
    if (auto struct_type = inst.TryAs<SemIR::StructType>()) {
      for (const auto& field :
           context.struct_type_fields().Get(struct_type->fields_id)) {
        worklist.push_back(
            context.types().GetTypeIdForTypeInstId(field.type_inst_id));
      }
      continue;
    }
    if (IsPayloadFreeChoice(context, adapted_type_id)) {
      continue;
    }
    if (!inst.Is<SemIR::IntType>() && !inst.Is<SemIR::FloatType>() &&
        !inst.Is<SemIR::BoolType>() && !inst.Is<SemIR::PointerType>() &&
        !IsCoreOptionalOfPointer(context, leaf_type_id)) {
      return false;
    }
  }
  return true;
}

}  // namespace Carbon::Check
