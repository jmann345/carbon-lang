// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_TYPE_H_
#define CARBON_TOOLCHAIN_CHECK_TYPE_H_

#include <cstdint>

#include "llvm/ADT/ArrayRef.h"
#include "toolchain/check/context.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

// Enforces that an integer type has a valid bit width.
auto ValidateIntType(Context& context, SemIR::LocId loc_id,
                     SemIR::IntType result) -> bool;

// Enforces that an array type has a valid bound. Diagnostics are emitted at
// `loc_id`.
auto ValidateArrayType(Context& context, SemIR::LocId loc_id,
                       SemIR::ArrayType result) -> bool;

// Enforces that a float type has a valid bit width. If the `float_kind` field
// is `None`, sets it to a suitable kind for the bit width.
auto ValidateFloatTypeAndSetKind(Context& context, SemIR::LocId loc_id,
                                 SemIR::FloatType& result) -> bool;

// Gets the type to use for an unbound associated entity declared in this
// interface. For example, this is the type of `I.T` after
// `interface I { let T: type; }`. The name of the interface is used for
// diagnostics.
// TODO: Should we use a different type for each such entity, or the same type
// for all associated entities?
auto GetAssociatedEntityType(Context& context, SemIR::InterfaceId interface_id,
                             SemIR::SpecificId interface_specific_id)
    -> SemIR::TypeId;

// Gets a singleton type. The returned type will be complete. Requires that
// `singleton_id` is already validated to be a singleton.
auto GetSingletonType(Context& context, SemIR::TypeInstId singleton_id)
    -> SemIR::TypeId;

// Gets a const-qualified version of a type.
auto GetConstType(Context& context, SemIR::TypeInstId inner_type_id)
    -> SemIR::TypeId;

// Gets a qualified version of a type.
auto GetQualifiedType(Context& context, SemIR::TypeId type_id,
                      SemIR::TypeQualifiers quals) -> SemIR::TypeId;

// Gets a class type.
auto GetClassType(Context& context, SemIR::ClassId class_id,
                  SemIR::SpecificId specific_id) -> SemIR::TypeId;

// Gets a C++ function pointer type. The returned type will be complete.
auto GetCppFunctionPointerType(Context& context,
                               SemIR::ClangFunctionPointerTypeId clang_type_id)
    -> SemIR::TypeId;

// Returns whether only a specific tells which kind of type `type_id` is: a type
// parameter `T`, or a type that is computed from one, such as `T.Elem`.
auto IsTypeOfUnknownKind(Context& context, SemIR::TypeId type_id) -> bool;

// Gets a C++ overload set type. The returned type will be complete.
auto GetCppOverloadSetType(Context& context,
                           SemIR::CppOverloadSetId overload_set_id,
                           SemIR::SpecificId specific_id) -> SemIR::TypeId;

// Gets the type of a Carbon `overload fn` set. The returned type will be
// complete.
auto GetOverloadSetType(Context& context, SemIR::OverloadSetId overload_set_id,
                        SemIR::SpecificId specific_id) -> SemIR::TypeId;

// Gets the type of the requirement `function_id` of a `template constraint`
// named with no self type that satisfies it; `specific_id` is the constraint's
// specific, without `Self`. The returned type will be complete.
auto GetStructuralRequirementType(Context& context,
                                  SemIR::FunctionId function_id,
                                  SemIR::SpecificId specific_id)
    -> SemIR::TypeId;

// Gets a C++ template name type. The returned type will be complete.
auto GetCppTemplateNameType(Context& context, SemIR::EntityNameId name_id,
                            SemIR::ClangDeclId decl_id) -> SemIR::TypeId;

// Gets a function type. The returned type will be complete.
auto GetFunctionType(Context& context, SemIR::FunctionId fn_id,
                     SemIR::SpecificId specific_id) -> SemIR::TypeId;

auto GetVtableType(Context& context, SemIR::VtableId vtable_id)
    -> SemIR::TypeId;

// Gets the type of an associated function with the `Self` parameter bound to
// a particular value. The returned type will be complete.
auto GetFunctionTypeWithSelfType(Context& context,
                                 SemIR::TypeInstId interface_function_type_id,
                                 SemIR::InstId self_id) -> SemIR::TypeId;

// Gets a generic class type, which is the type of a name of a generic class,
// such as the type of `Vector` given `class Vector(T: type)`. The returned
// type will be complete.
auto GetParameterizedClassType(Context& context, SemIR::ClassId class_id,
                               SemIR::SpecificId enclosing_specific_id)
    -> SemIR::TypeId;

// Gets a generic interface type, which is the type of a name of a generic
// interface, such as the type of `AddWith` given
// `interface AddWith(T: type)`. The returned type will be complete.
auto GetGenericInterfaceType(Context& context, SemIR::InterfaceId interface_id,
                             SemIR::SpecificId enclosing_specific_id)
    -> SemIR::TypeId;

// Gets a generic named constraint type, which is the type of a name of a
// generic named constraint, such as the type of `AddWith` given `constraint
// AddWith(T: type)`. The returned type will be complete.
auto GetGenericNamedConstraintType(Context& context,
                                   SemIR::NamedConstraintId named_constraint_id,
                                   SemIR::SpecificId enclosing_specific_id)
    -> SemIR::TypeId;

// Gets the facet type corresponding to a particular interface.
auto GetInterfaceType(Context& context, SemIR::InterfaceId interface_id,
                      SemIR::SpecificId specific_id) -> SemIR::TypeId;

// Gets the facet type corresponding to a particular named constraint.
auto GetNamedConstraintType(Context& context,
                            SemIR::NamedConstraintId named_constraint_id,
                            SemIR::SpecificId specific_id) -> SemIR::TypeId;

// Gets the facet type for the given `declared_facet_type`.
auto GetFacetType(Context& context,
                  const SemIR::DeclaredFacetType& declared_facet_type)
    -> SemIR::TypeId;

// Gets the type contained within the given facet value.
auto GetFacetAccessType(Context& context, SemIR::InstId facet_value_inst_id)
    -> SemIR::TypeId;

// Returns a pointer type whose pointee type is `pointee_type_id`. The returned
// type will be complete.
auto GetPointerType(Context& context, SemIR::TypeInstId pointee_type_id)
    -> SemIR::TypeId;

// If `type_id` is `Core.Array(T, N)` or a primitive array type, returns the
// primitive array type that it is or adapts. Otherwise, returns `std::nullopt`.
auto TryGetAsArrayType(Context& context, SemIR::LocId loc_id,
                       SemIR::TypeId type_id)
    -> std::optional<SemIR::ArrayType>;

// Gets the pack type `«element_type; arity»`: the type of a pack expansion
// segment of `arity` elements of type `element_type`. `element_id` can instead
// be a compile-time pack of types or facets of arity `arity_id`, for the pack
// type `⟬each T⟭`.
auto GetPackType(Context& context, SemIR::InstId element_id,
                 SemIR::InstId arity_id) -> SemIR::TypeId;

// Returns whether `pack_type` is the type of a pack whose elements' types are
// the elements of a compile-time pack, `⟬each T⟭`.
auto IsHeterogeneousPackType(Context& context, SemIR::PackType pack_type)
    -> bool;

// If `type_inst_id` is an each-name of a compile-time pack of types or facets,
// `each T`, returns that pack and its arity.
auto GetEachNameTypePack(Context& context, SemIR::TypeInstId type_inst_id)
    -> std::optional<std::pair<SemIR::InstId, SemIR::InstId>>;

// Gets the type of a pack of `arity_id` elements of type
// `element_type_inst_id`: `«E; N»`, or `⟬each T⟭` when the element type is the
// each-name `each T`, whose arity is then `T`'s (docs/design/variadics.md,
// "Explicit deduced arities": a binding whose type contains an each-name is
// not rewritten to an arity coercion).
auto GetPackTypeForElementType(Context& context,
                               SemIR::TypeInstId element_type_inst_id,
                               SemIR::InstId arity_id) -> SemIR::TypeId;

// Gets the type of an element of a value of `pack_type` on the current
// iteration of the enclosing pack expansion: the type of `each x`. For
// `⟬each T⟭`, this is `each T`, a type that depends on the pack index
// (docs/design/variadics.md, "Iterative typechecking of pack expansions").
auto GetPackElementType(Context& context, SemIR::LocId loc_id,
                        SemIR::PackType pack_type) -> SemIR::TypeId;

// Returns the type of the element at `index` of a value of the pack type
// `pack_type`, whose arity is known. An element of a pack of facets is the type
// that the facet is: a symbolic facet whose facet type is exactly the pack's,
// such as `T` deduced for `each U: I` from `x: T` with `T: I`, is not a
// `FacetValue`, so its type is its facet access type.
auto GetPackElementTypeId(Context& context, SemIR::PackType pack_type,
                          uint64_t index) -> SemIR::TypeId;

// Returns a struct type. A class representation specifies its base index.
auto GetStructType(Context& context, SemIR::StructTypeFieldsId fields_id,
                   SemIR::ElementIndex base_index = SemIR::ElementIndex::None)
    -> SemIR::TypeId;

// Returns a tuple type with the given element types.
auto GetTupleType(Context& context, llvm::ArrayRef<SemIR::InstId> type_inst_ids)
    -> SemIR::TypeId;

// Returns a pattern type with the given expected scrutinee type.
auto GetPatternType(Context& context, SemIR::TypeId expected_type_id)
    -> SemIR::TypeId;

// Returns the type component of the given form value.
auto GetTypeComponent(Context& context, SemIR::InstId form_inst_id)
    -> SemIR::TypeId;

// Returns an unbound element type.
auto GetUnboundElementType(Context& context, SemIR::TypeInstId class_type_id,
                           SemIR::TypeInstId element_type_id) -> SemIR::TypeId;

// Given a facet, returns its canonical facet representation.
//
// Facet values can be converted to `type` by wrapping them in an `as type`
// conversion. While this wraps the facet in an additional instruction, it does
// not destroy access to the underlying facet. This operation unwraps the
// `as type` conversion if present so that there's only one (canonical) way to
// represent the underlying facet, and returns the canonical inst from the
// facet's constant value.
//
// This extra canonicalization step of unwrapping `as type` is important for
// constant comparison of facet values, when the `as type` conversion is not
// required to compare as a different value.
//
// For all facets other than `<facet> as type`, the canonical inst from the
// facet's constant value is returned.
auto GetCanonicalFacet(const SemIR::File& sem_ir, SemIR::InstId inst_id)
    -> SemIR::InstId;
auto GetCanonicalFacet(const SemIR::File& sem_ir, SemIR::ConstantId const_id)
    -> SemIR::ConstantId;

// If `inst_id` is a `facet as type`, return that canonical facet inside the
// conversion. Otherwise, return None.
//
// In particular, this returns None for non-canonical instructions if no
// conversion was unwrapped, to preserve source locations in the caller.
auto TryGetCanonicalFacet(const SemIR::File& sem_ir, SemIR::InstId inst_id)
    -> SemIR::InstId;

// Returns whether `type_id` is a complete `choice` none of whose alternatives
// has a payload: its object representation is only its discriminant, so it is
// trivially copyable and trivially destructible, like a C++ enum.
auto IsPayloadFreeChoice(Context& context, SemIR::TypeId type_id) -> bool;

// Returns the canonical overlapping layout of a choice's completed payload
// tuples. It stays dependent while any of their types are symbolic.
auto GetChoicePayloadLayout(Context& context,
                            SemIR::StructTypeFieldsId fields_id)
    -> SemIR::CustomLayoutId;

// Whether this specific names a choice with an already rejected layout.
// Does not initiate completion or treat a pending witness as an error.
auto HasRejectedChoiceLayout(Context& context, SemIR::SpecificId specific_id)
    -> bool;

// Checks a generic choice's payload operations on its concrete candidate
// completion witness, before further uses of the specific can observe it.
auto ValidateChoicePayloads(Context& context, SemIR::InstId decl_id,
                            SemIR::ConstantId witness_id) -> bool;

// Check the concrete payload type, including any operations on an adapter.
// After this lookup, a later impl cannot change the selected operations.
enum class ChoicePayloadStatus {
  Admitted,
  NoCopyOrDestroy,
  NonTrivialMove,
  Error
};
auto CheckChoicePayloadOperations(Context& context, SemIR::LocId loc_id,
                                  SemIR::TypeId type_id) -> ChoicePayloadStatus;

// As above, with a diagnostic when a required operation is unavailable.
auto RequireChoicePayloadOperations(Context& context, SemIR::LocId loc_id,
                                    SemIR::TypeId type_id) -> bool;

// Whether a completed concrete type has one of the representations currently
// supported for a deferred choice payload. This does not perform impl lookup.
auto IsInSliceChoicePayloadType(Context& context, SemIR::TypeId type_id)
    -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_TYPE_H_
