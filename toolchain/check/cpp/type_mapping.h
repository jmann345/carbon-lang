// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_TYPE_MAPPING_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_TYPE_MAPPING_H_

#include "clang/AST/Type.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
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
//
// A type that mentions a C++ class that only another library declares has no
// mapping, and is reported at `loc_id` in any case. C++ code in this file could
// take another function or template for it than C++ code that has the class.
auto MapToCppType(Context& context, SemIR::LocId loc_id, SemIR::TypeId type_id,
                  bool diagnose = true) -> clang::QualType;

// The same, but for a type that mentions such a class. The caller must not ask
// C++ about the type without `DiagnoseHiddenCppType`.
auto MapToCppTypeEvenIfHidden(Context& context, SemIR::TypeId type_id,
                              bool diagnose = true) -> clang::QualType;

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
