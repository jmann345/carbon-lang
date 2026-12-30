// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_THUNK_H_
#define CARBON_TOOLCHAIN_CHECK_THUNK_H_

#include "toolchain/check/context.h"
#include "toolchain/check/deferred_definition_worklist.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/thunk.h"

namespace Carbon::Check {

// Given a function signature and a callee function, build a thunk that matches
// the given signature and calls the specified callee. If
// `override_self_type_id` is not `None`, this thunk wraps a virtual function
// override declared in the given type. Returns the callee unchanged if it can
// be used directly.
auto BuildThunk(Context& context, SemIR::FunctionId signature_id,
                SemIR::SpecificId signature_specific_id,
                SemIR::TypeId override_self_type_id, SemIR::InstId callee_id,
                bool defer_definition) -> SemIR::InstId;

// Returns whether a direct call to a thunk has to call the thunk, because it
// converts the result to another type. Otherwise, a call to the callee of the
// thunk can replace it.
auto ThunkConvertsResult(Context& context, const SemIR::ThunkInfo& thunk_info)
    -> bool;

// Returns whether a direct call that replaces a call to the thunk converts the
// callee's result to the declared type itself. That is the case for a `val`
// result, which the thunk can't convert, unless the call can run during
// compilation, where the conversion wouldn't be constant.
auto CallerConvertsThunkValueResult(Context& context,
                                    const SemIR::ThunkInfo& thunk_info) -> bool;

// Builds a call to a function that forwards a call argument list `call_arg_ids`
// built for `function_id` to a call to `callee_id`, for use when building a
// call from a thunk to its target. `param_pattern_ids` contains the parameter
// patterns of `function_id`. `specific_id` is the specific of `function_id` if
// this replaces a call to it, and `None` in its body. If
// `override_self_type_id` is not `None`, `callee_id` refers to a virtual
// function override declared in the given type. If `callee_id` is a
// `SpecificFunction`, the specific's arguments are passed for the callee's
// symbolic binding patterns, between the runtime arguments.
auto PerformThunkCall(Context& context, SemIR::LocId loc_id,
                      SemIR::FunctionId function_id,
                      SemIR::SpecificId specific_id,
                      llvm::ArrayRef<SemIR::InstId> param_pattern_ids,
                      llvm::ArrayRef<SemIR::InstId> call_arg_ids,
                      SemIR::InstId callee_id,
                      SemIR::TypeId override_self_type_id) -> SemIR::InstId;

// Builds the definition for a thunk whose definition was deferred until the end
// of the enclosing scope.
auto BuildThunkDefinition(Context& context,
                          DeferredDefinitionWorklist::DefineThunk&& task)
    -> void;

// Given a declaration of a thunk and the function that it should call,
// build a thunk body for calling a Carbon function from a C++
// function. If the callee has a return value, the thunk returns it
// through an explicit output parameter. If export_as_constructor is true, the
// output parameter comes before all other parameters (to match the Itanium ABI
// for constructors), and otherwise it comes after. If `scope_specific_id` is
// not `None`, the callee is a member of that specific of its generic class.
// Otherwise, if `callee_specific_id` is not `None`, the callee is called with
// that specific.
auto BuildThunkDefinitionForExport(
    Context& context, SemIR::FunctionId thunk_function_id,
    SemIR::FunctionId callee_function_id, SemIR::InstId thunk_id,
    SemIR::InstId callee_id, SemIR::SpecificId scope_specific_id,
    bool export_as_constructor, SemIR::SpecificId callee_specific_id) -> void;

// Build the Carbon function that the C++ destructor exported for the given
// class calls. It runs the class's own `Core.DestroyImpl.Op`, and doesn't
// destroy the fields or base of the class: the C++ destructor does that.
auto BuildDestroyThunk(Context& context, SemIR::LocId loc_id,
                       const SemIR::Class& class_info) -> SemIR::FunctionId;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_THUNK_H_
