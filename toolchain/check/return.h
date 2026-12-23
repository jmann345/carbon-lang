// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_RETURN_H_
#define CARBON_TOOLCHAIN_CHECK_RETURN_H_

#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/parse/node_ids.h"

namespace Carbon::Check {

// Gets the function that a `return` statement in the current context would
// return from.
auto GetCurrentFunctionForReturn(Context& context) -> SemIR::Function&;

// Produces a note that the given function has no explicit return type.
auto NoteNoReturnTypeProvided(DiagnosticBuilder& diag,
                              const SemIR::Function& function) -> void;

// Produces a note describing the return type of the given function, which
// must be a function whose definition is currently being checked.
auto NoteReturnType(DiagnosticBuilder& diag, const SemIR::Function& function)
    -> void;

// Produces a note that the return type of the given function is deduced, for a
// function whose return type has not been deduced yet.
auto NoteReturnTypeIsDeduced(DiagnosticBuilder& diag,
                             const SemIR::Function& function) -> void;

// Produces a note pointing at the given function's declared return form.
auto NoteReturnForm(DiagnosticBuilder& diag, const SemIR::Function& function)
    -> void;

// Produces a note pointing at the currently in scope `returned var`.
auto NoteReturnedVar(DiagnosticBuilder& diag, SemIR::InstId returned_var_id)
    -> void;

// Gets the return parameter corresponding to `function`'s `returned var`.
// Returns None if the `returned var` doesn't correspond to a return parameter
// (e.g. because it doesn't have an in-place init representation).
auto GetReturnedVarParam(Context& context, const SemIR::Function& function)
    -> SemIR::InstId;

// Checks a `returned var` binding and registers it as the current `returned
// var` in this scope.
auto RegisterReturnedVar(Context& context, Parse::NodeId returned_node,
                         Parse::NodeId type_node, SemIR::TypeId type_id,
                         SemIR::InstId bind_id, SemIR::NameId name_id) -> void;

// Checks and builds SemIR for a `return;` statement.
auto BuildReturnWithNoExpr(Context& context, SemIR::LocId loc_id) -> void;

// Checks and builds SemIR for a `return <expression>;` statement, or for an
// early return in the middle of an expression that has made the `pending`
// objects, for which see `AddReturnInstWithCleanups`.
auto BuildReturnWithExpr(Context& context, SemIR::LocId loc_id,
                         SemIR::InstId expr_id,
                         llvm::ArrayRef<PendingObject> pending = {}) -> void;

// Checks and builds SemIR for a `return var;` statement.
auto BuildReturnVar(Context& context, Parse::ReturnStatementId node_id) -> void;

// Deduces the return type of the current function, which must have an
// undeduced return type, from the `return` statements in its body, and
// completes the initialization of their return values. Called at the end of the
// function body. Returns false if there are no `return` statements to deduce
// from, after diagnosing that.
auto DeduceReturnTypeAtEndOfBody(Context& context,
                                 SemIR::FunctionId function_id) -> bool;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_RETURN_H_
