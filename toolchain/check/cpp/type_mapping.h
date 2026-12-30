// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_TYPE_MAPPING_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_TYPE_MAPPING_H_

#include "clang/AST/Type.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/sem_ir/clang_decl.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class ClassTemplateDecl;
}  // namespace clang

namespace Carbon::Check {

// Converts a Carbon type to a corresponding C++ type. This uses the default
// type mapping, which is suitable for template arguments, typedefs, etc. but
// may not be the right mapping to use in a function signature. Returns a null
// type if there is no mapping.
//
// A class that cannot be exported to C++ is diagnosed, unless `diagnose` is
// false. Then the type of a function, whose mapping exports the function, has
// no mapping. To export a class that is a member of another class completes
// that one, and errors in its fields, base, destructor and virtual functions
// are reported in any case.
auto MapToCppType(Context& context, SemIR::TypeId type_id, bool diagnose = true)
    -> clang::QualType;

// Looks up a C++ class template by name, and returns its declaration, or
// `nullptr` if the lookup finds no class template. `name_components` is the
// full path of the template, including any namespaces, separated into separate
// strings. Used for the `Carbon::expected` support header's template
// (docs/design/error_handling.md, "Exporting fallible Carbon functions").
auto LookupCppClassTemplate(
    Context& context, std::initializer_list<llvm::StringRef> name_components)
    -> clang::ClassTemplateDecl*;

// Looks up a C++ type by name, and returns it, or a null type if the lookup
// finds no type declaration. `name_components` is as for
// `LookupCppClassTemplate`.
auto LookupCppType(Context& context,
                   std::initializer_list<llvm::StringRef> name_components)
    -> clang::QualType;

// Returns the canonical type of `type`, except that a pointer in it is
// `_Nonnull` if the one in its place in `source` is annotated as `_Nonnull`. A
// pointer and an array can be in each other's place. Where `source` has
// nothing, as `nullptr_t` for what a pointer points to, `type` decides.
auto WithNullabilityOf(clang::ASTContext& ast_context, clang::QualType type,
                       clang::QualType source) -> clang::QualType;

// If the parameter for argument `index` of a call to `callee` is a pointer or
// an array, returns its type, where a pointer is only non-null if C++ declares
// it as `_Nonnull`. The type of the imported parameter, `param_type_id`,
// assumes that also where a template parameter stands for the pointer type.
// Returns this type if the difference doesn't matter for an argument of type
// `arg_type_id`. The index counts Carbon call arguments, including `self` first
// for a method.
auto GetCppParameterType(Context& context, SemIR::LocId loc_id,
                         const SemIR::ClangDecl& callee, unsigned index,
                         SemIR::TypeId arg_type_id, SemIR::TypeId param_type_id)
    -> SemIR::TypeId;

// Returns whether both types are the same pointer type in C++, and the source
// is non-null wherever the destination is, also in what the pointer points to.
auto IsSameCppPointer(Context& context, SemIR::TypeId source_type_id,
                      SemIR::TypeId dest_type_id) -> bool;

// Whether argument `index` binds a pointer variable to a forwarding reference
// that lost its non-null annotation during template argument deduction.
// The index counts Carbon call arguments, including `self` first for a method.
auto IsCppForwardedPointer(Context& context, const SemIR::ClangDecl& callee,
                           unsigned index, SemIR::TypeId arg_type_id,
                           SemIR::TypeId param_type_id) -> bool;

// Invents a Clang argument expression to use in overload resolution to
// represent the given Carbon argument instruction.
auto InventClangArg(Context& context, SemIR::InstId arg_id) -> clang::Expr*;

// For each arg, invents a Clang argument expression to use in overload
// resolution or argument dependent lookup (ADL) to represent the given Carbon
// argument instructions. Returns std::nullopt if any arg failed.
auto InventClangArgs(Context& context, llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> std::optional<llvm::SmallVector<clang::Expr*>>;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_TYPE_MAPPING_H_
