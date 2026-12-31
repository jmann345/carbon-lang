// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CUSTOM_WITNESS_H_
#define CARBON_TOOLCHAIN_CHECK_CUSTOM_WITNESS_H_

#include <optional>
#include <utility>

#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

// Builds a witness that the given type implements the given interface,
// populating it with the specified set of values. Returns a corresponding
// lookup result. Produces a diagnostic and returns `None` if the specified
// values aren't suitable for the interface.
auto BuildCustomWitness(Context& context, SemIR::LocId loc_id,
                        SemIR::ConstantId query_self_const_id,
                        SemIR::SpecificInterface query_specific_interface,
                        llvm::ArrayRef<SemIR::InstId> values) -> SemIR::InstId;

// Builds a witness that the given type is copyable via a primitive copy.
auto BuildPrimitiveCopyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId;

// Builds a concrete extending adapter's Core.Copy witness using the selected
// witness for its immediate adapted type.
auto BuildExtendingCopyWitness(Context& context, SemIR::LocId loc_id,
                               SemIR::ConstantId query_self_const_id,
                               SemIR::SpecificInterface copy,
                               SemIR::TypeId adapted_type_id,
                               SemIR::InstId adapted_witness_id)
    -> SemIR::InstId;

// Returns a manufactured operator function.
// `param_types` contains the parameter types. The first element of
// `param_types` is treated as the `self` type, and any subsequent elements
// are treated as the types of the remaining explicit parameters.
// The `interface_id` is the interface containing the `op_name` function, which
// should be an interface in Core.
auto MakeBuiltinOperatorFunction(Context& context, SemIR::LocId loc_id,
                                 llvm::ArrayRef<SemIR::TypeId> param_types,
                                 SemIR::TypeId return_type_id,
                                 CoreIdentifier op_name,
                                 SemIR::BuiltinFunctionKind builtin_kind,
                                 SemIR::InterfaceId interface_id)
    -> SemIR::InstId;

// Builds a witness that the given type is trivially destroyable.
auto BuildTrivialSubobjectDestroyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId;

// Returns true if the class's declaration shape admits triviality for export:
// no base class, no vtable, not dynamic, not abstract. Shared between the top
// level of `IsTriviallyCopyableForExport` (check/cpp/export.cpp) and the
// nested-class recursion inside `IsTriviallyDestructible`, so a nested class
// field passes the same shape gate as the exported class itself.
auto HasTrivialClassShapeForExport(const SemIR::Class& class_info) -> bool;

// Returns true if destroying a value of the given concrete, complete type is
// trivially a no-op, and the type has a shape that C++ can copy as bytes too.
// C++-owned classes (destroyed by their imported destructor), choice types and
// classes failing `HasTrivialClassShapeForExport` never have such a shape, at
// any nesting depth. For the other types, impl lookup of `Core.TrivialDestroy`
// decides, as for the destruction of an object in Carbon. This is a use of the
// type at `loc_id`. Consumers: the union field rule (`ComputeUnionObjectRepr`,
// check/class.cpp) and the C++ export triviality predicate
// (`IsTriviallyCopyableForExport`, check/cpp/export.cpp) — the single
// trivially-copyable predicate.
auto IsTriviallyDestructible(Context& context, SemIR::LocId loc_id,
                             SemIR::TypeId type_id) -> bool;

// Returns true if impl lookup for a class type in the given field's object
// representation selects a `Core.Copy` impl declared outside package `Core`.
// An impl for another specific of the same class doesn't count. The field type
// must be concrete and complete. This is the "user-provided copy operation"
// half of the union field rule (docs/design/unions.md, "Trivially destructible
// and trivially copyable types"). The prelude's own
// `Copy` impls are trusted as bitwise over trivially destructible shapes, so
// `i32`, `T*`, `Core.String` and `Core.Optional(T*)` fields all answer false.
// Non-class kinds answer false; the destructible half
// (`IsTriviallyDestructible`) already rejects the kinds this walk does not
// know. A concrete miss for an admitted field is rechecked at the end of
// the file in case a later declaration would change this result.
auto HasNonTrivialUserCopyImpl(Context& context, SemIR::LocId loc_id,
                               SemIR::TypeId type_id) -> bool;

// Returns whether a value of the struct or tuple type `type_id` is copied by a
// call of `Core.Copy.Op` instead of field by field. For a concrete type, that
// is when an `impl` of `Core.Copy` declared outside package `Core` copies it,
// which is then more specific than the field-wise copy. For a symbolic type,
// where such an `impl` may be chosen for a specific, it is whenever the type
// implements `Core.Copy`. Returns false for every other type, and for a
// template-dependent type, which a template copies field by field.
auto IsAggregateCopiedByCopyOp(Context& context, SemIR::LocId loc_id,
                               SemIR::TypeId type_id) -> bool;

// Returns true if copying the bytes of an object of the given concrete,
// complete type copies the object, and destroying the object does nothing: the
// type is trivially copyable as defined in docs/design/unions.md, "Trivially
// destructible and trivially copyable types".
//
// The two predicates above answer more cautiously, and the rules that use them
// depend on that: this one also accepts choices, trivially copyable C++ types,
// and classes with a base or with virtual functions. As above, it trusts the
// `Core.Copy` impls that package `Core` declares.
//
// TODO: This doesn't look at a `Core.DestroyImpl` or `Core.Copy` impl for a
// built-in type, aggregate itself, or C++ class. So the answer is
// wrong for a type that has one, or a part of which has one. These types are
// added to `unchecked`.
auto IsTriviallyCopyable(
    Context& context, SemIR::LocId loc_id, SemIR::TypeId type_id,
    llvm::SmallVectorImpl<SemIR::TypeId>* unchecked = nullptr) -> bool;

// Looks up the `impl` of a `Core` interface without parameters for `type_id`.
auto LookupCoreImplWitness(Context& context, SemIR::LocId loc_id,
                           CoreIdentifier interface_name, SemIR::TypeId type_id)
    -> SemIR::InstBlockIdOrError;

// The objects that a transfer has to work for.
enum class TransferRole : uint8_t {
  // Each object that a reference to the type can designate. That includes the
  // base part of an object of a derived class, whose dispatch has to survive.
  Any,
  // Only an object that isn't the base part of another one, or that is
  // transferred together with the object that it is a part of.
  Complete,
};

// Returns whether copying the bytes of a completed value of the type transfers
// it into the place of an object with the given role. For a symbolic type, this
// has to hold for each specific.
auto CanTransferBytes(Context& context, SemIR::LocId loc_id,
                      SemIR::TypeId self_type_id, TransferRole role) -> bool;

// Returns whether an assignment to an object of `type_id` moves the new value
// from a temporary with `MoveObjectByParts` (docs/design/moves.md, "How to
// transfer an object"). The type is concrete, a copy of its bytes doesn't move
// it into each object that a reference to the type can designate, and each part
// can be moved.
auto IsMovedByParts(Context& context, SemIR::LocId loc_id,
                    SemIR::TypeId type_id) -> bool;

// Moves the object in the temporary storage `source_id` to `dest_id`, whose old
// value was destroyed, and destroys the C++ objects that a constructor moved
// from. That ends the lifetime of the source. Its type satisfies
// `IsMovedByParts`.
auto MoveObjectByParts(Context& context, SemIR::LocId loc_id,
                       SemIR::InstId dest_id, SemIR::InstId source_id) -> void;

// Whether a deferred part of a nested choice has trivial operations.
auto IsTrivialUncheckedPart(Context& context, SemIR::LocId loc_id,
                            SemIR::TypeId type_id) -> bool;

// Returns the first non-trivial deferred parameter in a nested choice,
// or None if this complete concrete type contains no such parameter.
auto FindNontrivialUncheckedPart(Context& context, SemIR::LocId loc_id,
                                 SemIR::TypeId type_id) -> SemIR::TypeId;

// Returns whether `IsTriviallyCopyable` is true for each part of each payload
// of a `choice`, and no type in it has an `impl` that the TODO above names.
auto HasOnlyTrivialPayloads(Context& context, SemIR::LocId loc_id,
                            SemIR::ClassType class_type) -> bool;

// For structs with the same field names, append corresponding field types
// in left-hand order and return the matching right-hand indices. Otherwise
// return nullopt without appending anything.
auto AppendStructFieldTypes(
    Context& context, SemIR::TypeId lhs, SemIR::TypeId rhs,
    llvm::SmallVectorImpl<std::pair<SemIR::TypeId, SemIR::TypeId>>& pairs)
    -> std::optional<llvm::SmallVector<int>>;

// Given an interface, returns the corresponding enum if it's covered by
// `CoreInterface`, or `Unknown` if it's some other interface.
auto GetCoreInterface(Context& context, SemIR::InterfaceId interface_id)
    -> SemIR::CoreInterface;

// Maps a `CoreInterface` to its `CoreIdentifier` equivalent.
auto AsCoreIdentifier(SemIR::CoreInterface core_interface) -> CoreIdentifier;

// Returns a witness for a `CoreInterface` `CustomWitness`. A return value of
// `None` indicates a non-final witness should be produced, while `std::nullopt`
// indicates the query is final and no witness can be produced.
//
// If `build_witness` is false, this function always returns `None` as the
// witness, whether it would be final or not. It is used to indicate the
// presence of such a witness without adding instructions for it.
auto LookupCustomWitness(Context& context, SemIR::LocId loc_id,
                         SemIR::CoreInterface core_interface,
                         SemIR::ConstantId query_self_const_id,
                         SemIR::SpecificInterface query_specific_interface,
                         bool build_witness) -> std::optional<SemIR::InstId>;

// Returns whether the custom witness for `core_interface` and the query self
// is the least specific candidate: impl lookup tries the candidate `impl`s
// first and uses the custom witness only when none matches. Such a witness
// stands for an operation that the language provides for every type of a
// kind, so an `impl` that a user declares for one type is more specific and
// wins (docs/design/generics/details.md, "Lookup resolution and
// specialization"). This is the case for `Core.Copy` of a choice type, which a
// user can extend with an out-of-line `impl` (docs/design/sum_types.md), and
// for `Core.Copy` and `Core.EqWith` of a struct type, which is copied and
// compared field by field (docs/design/classes.md, "Operations performed
// field-wise"). It is
// not the case for a native `union`, whose copy is always a copy of its bytes
// (docs/design/unions.md, "Initialization and assignment").
auto IsFallbackCustomWitness(Context& context,
                             SemIR::CoreInterface core_interface,
                             SemIR::ConstantId query_self_const_id) -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CUSTOM_WITNESS_H_
