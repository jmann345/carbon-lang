// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_CALL_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_CALL_H_

#include "toolchain/check/context.h"
#include "toolchain/sem_ir/cpp_overload_set.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class TemplateArgumentListInfo;
class TemplateDecl;
}  // namespace clang

namespace Carbon::Check {

// Returns whether any candidate can bind an object during member access.
auto HasCppInstanceMethod(const SemIR::CppOverloadSet& overloads) -> bool;

// Passes a provisionally bound object only to an instance method.
auto BindCppCallObject(Context& context, SemIR::CalleeFunction& fn,
                       SemIR::InstId self_id) -> void;

// Converts a call argument list into a Clang template argument list for a given
// template. Returns true on success, or false if an error was diagnosed.
//
// If `diagnose` is false, errors will be suppressed.
auto ConvertArgsToTemplateArgs(Context& context,
                               clang::TemplateDecl* template_decl,
                               llvm::ArrayRef<SemIR::InstId> arg_ids,
                               clang::TemplateArgumentListInfo& arg_list,
                               bool diagnose = true) -> bool;

// Checks and builds SemIR for a call to a C++ function in the given overload
// set with self `self_id` and arguments `arg_ids`. `is_desugared`
// indicates that this call was was produced by desugaring, not written as a
// function call in user code, so arguments to `ref` parameters aren't required
// to have `ref` tags.
//
// `callee_expr_id` is the expression naming the overload set, which is what a
// diagnostic about the call marks.
//
// Chooses the best viable C++ function by performing Clang overloading
// resolution over the overload set.
//
// The selected method determines whether the call uses the bound object.
//
// A set with a single non-templated function goes through the same rules for
// overloading resolution. This is to make sure that calls that have no viable
// implicit conversion sequence are rejected even when an implicit conversion is
// possible. Keeping the same behavior here for consistency and supporting
// migrations so that the migrated callers from C++ remain valid.
auto PerformCallToCppFunction(Context& context, SemIR::LocId loc_id,
                              SemIR::InstId callee_expr_id,
                              SemIR::CppOverloadSetId overload_set_id,
                              SemIR::InstId self_id,
                              llvm::ArrayRef<SemIR::InstId> arg_ids,
                              bool is_desugared) -> SemIR::InstId;

// Checks and builds SemIR for a call to a C++ template name with arguments
// `arg_ids`.
//
// Converts the arguments to a C++ template argument list and attempts to
// instantiate a template specialization and import a declaration of it.
auto PerformCallToCppTemplateName(Context& context, SemIR::LocId loc_id,
                                  SemIR::ClangDeclId template_decl_id,
                                  llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> SemIR::InstId;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_CALL_H_
