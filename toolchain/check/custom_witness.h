// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CUSTOM_WITNESS_H_
#define CARBON_TOOLCHAIN_CHECK_CUSTOM_WITNESS_H_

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
                        llvm::ArrayRef<SemIR::InstId> values,
                        bool is_for_adapter = false) -> SemIR::InstId;

// Builds a witness that the given type is copyable via a primitive copy.
auto BuildPrimitiveCopyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId;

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
// trivially a no-op. This is the destroy machinery's own `DestroyFormat`
// classification (`GetDestroyFormat`, behind `LookupSubobjectDestroyWitness`)
// extended
// through composition: that query answers `NonTrivial` for every destroyable
// aggregate because its synthesized `SubobjectDestroy.Op` is a placeholder, so
// this
// walk recurses where it would look up member witnesses and keeps its scalar
// `Trivial` arm as the base case. C++-owned classes (destroyed by their
// imported destructor), choice types, classes failing
// `HasTrivialClassShapeForExport` (at any nesting depth), and classes covered
// by a user-declared `Core.Destroy` impl — in this file or in any imported
// IR's impl store, keyed on the class for a class-typed impl self (concrete
// or a symbolic specific, so the prelude's `Buf(T)` impl covers only `Buf`)
// and covering every class only for a blanket `impl forall [T] T as Destroy`
// (see `HasUserDestroyImpl`) — are never trivially destructible. Consumers:
// the union field rule (`ComputeUnionObjectRepr`, check/class.cpp) and the
// C++ export triviality predicate
// (`IsTriviallyCopyableForExport`, check/cpp/export.cpp) — the single
// trivially-copyable predicate.
auto IsTriviallyDestructible(Context& context, SemIR::TypeId type_id) -> bool;

// Returns true if a value of the given concrete, complete type contains,
// anywhere in its object representation, a class covered by an `impl` of
// `Core.Copy` that is declared outside package `Core` — the "user-provided
// copy operation" half of the union field rule (docs/design/unions.md,
// "Trivially destructible and trivially copyable types"). The prelude's own
// `Copy` impls are trusted as bitwise over trivially destructible shapes, so
// `i32`, `T*`, `Core.String` and `Core.Optional(T*)` fields all answer false.
// Non-class kinds answer false; the destructible half
// (`IsTriviallyDestructible`) already rejects the kinds this walk does not
// know. Consumer: the union field rule (`ComputeUnionObjectRepr`,
// check/class.cpp).
auto HasNonTrivialUserCopyImpl(Context& context, SemIR::TypeId type_id) -> bool;

// Returns true if copying the bytes of an object of the given concrete,
// complete type copies the object, and destroying the object does nothing: the
// type is trivially copyable as defined in docs/design/unions.md, "Trivially
// destructible and trivially copyable types".
//
// The two predicates above answer more cautiously, and the rules that use them
// depend on that: this one also accepts choices, trivially copyable C++ types,
// and classes with a base or with virtual functions, and it knows whether an
// impl is for another specific of a class. As above, it trusts the `Core.Copy`
// impls that package `Core` declares.
//
// TODO: This doesn't look at a `Core.DestroyImpl` or `Core.Copy` impl for a
// tuple, struct or array type itself, or for a C++ class. So the answer is
// wrong for a type that has one, or a part of which has one.
auto IsTriviallyCopyable(Context& context, SemIR::LocId loc_id,
                         SemIR::TypeId type_id) -> bool;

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

// If the query self is a class with `extend adapt`, looks for a witness of the
// adapted type, one level at a time, and makes one for the class that casts
// `self`, the other arguments and the result. This is for a query that has no
// other witness. The result is like that of `LookupCustomWitness`.
auto LookupAdapterWitness(Context& context, SemIR::LocId loc_id,
                          SemIR::CoreInterface core_interface,
                          SemIR::ConstantId query_self_const_id,
                          SemIR::SpecificInterface query_specific_interface,
                          bool build_witness) -> std::optional<SemIR::InstId>;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CUSTOM_WITNESS_H_
