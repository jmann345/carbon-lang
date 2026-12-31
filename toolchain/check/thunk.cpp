// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/thunk.h"

#include <utility>
#include <variant>

#include "toolchain/base/kind_switch.h"
#include "toolchain/check/call.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/deferred_definition_worklist.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/function.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/pointer_dereference.h"
#include "toolchain/check/return.h"
#include "toolchain/check/type.h"
#include "toolchain/diagnostics/diagnostic.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/thunk.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Adds and returns a new InstId that's equivalent to `inst_id`, but with
// constant values substituted from `specific_id`. `inst_id` must not depend
// on a binding pattern.
//
// TODO: Remove that restriction, and get rid of `ClonePattern`. The major
// open question is when and how to create the binding inst that corresponds
// to a binding pattern cloned via this function. `ScopeStack`, and specifically
// the compile-time binding stack, seems to require `SymbolicBinding`s to be
// created at the same time as the corresponding `SymbolicBindingPattern`s, but
// that would require this function to traverse through the dependencies of
// `inst_id` looking for binding patterns in order to eagerly create the
// corresponding bindings, which would defeat much of the purpose of this
// "shallow" approach to cloning.
static auto CloneInstId(Context& context, SemIR::SpecificId specific_id,
                        SemIR::InstId inst_id) -> SemIR::InstId {
  if (!inst_id.has_value()) {
    return SemIR::InstId::None;
  }

  return GetOrAddInst<SemIR::SpecificConstant>(
      context, SemIR::LocId(inst_id),
      {.type_id = SemIR::GetTypeOfInstInSpecific(context.sem_ir(), specific_id,
                                                 inst_id),
       .inst_id = inst_id,
       .specific_id = specific_id});
}

static auto CloneTypeInstId(Context& context, SemIR::SpecificId specific_id,
                            SemIR::TypeInstId inst_id) -> SemIR::TypeInstId {
  if (!inst_id.has_value()) {
    return SemIR::TypeInstId::None;
  }

  return context.types().GetAsTypeInstId(
      CloneInstId(context, specific_id, inst_id));
}

// Adds a pattern instruction for a thunk, copying the location from an existing
// instruction.
static auto RebuildPatternInst(Context& context, SemIR::InstId orig_inst_id,
                               SemIR::Inst new_inst) -> SemIR::InstId {
  // Ensure we built the same kind of instruction. In particular, this ensures
  // that the location of the old instruction can be reused for the new one.
  CARBON_CHECK(context.insts().Get(orig_inst_id).kind() == new_inst.kind(),
               "Rebuilt pattern with the wrong kind: {0} -> {1}",
               context.insts().Get(orig_inst_id), new_inst);
  return AddInst(context,
                 SemIR::LocIdAndInst::RuntimeVerified(
                     context.sem_ir(), SemIR::LocId(orig_inst_id), new_inst));
}

// Wrapper to allow the type to be specified as a template argument for API
// consistency with `AddInst`.
template <typename InstT>
static auto RebuildPatternInst(Context& context, SemIR::InstId orig_inst_id,
                               InstT new_inst) -> SemIR::InstId {
  return RebuildPatternInst(context, orig_inst_id, SemIR::Inst(new_inst));
}

// Makes a copy of the given binding pattern, with its type adjusted to be
// `new_pattern_type_id`.
static auto CloneBindingPattern(Context& context, SemIR::InstId pattern_id,
                                SemIR::AnyBindingPattern pattern,
                                SemIR::TypeId new_pattern_type_id,
                                SemIR::SpecificId specific_id)
    -> SemIR::InstId {
  auto entity_name = context.entity_names().Get(pattern.entity_name_id);
  CARBON_CHECK((pattern.kind == SemIR::SymbolicBindingPattern::Kind) ==
               entity_name.bind_index().has_value());
  // Get the transformed type of the binding.
  if (new_pattern_type_id == SemIR::ErrorInst::TypeId) {
    return SemIR::ErrorInst::InstId;
  }
  pattern.type_id = new_pattern_type_id;
  auto phase = BindingPhase::Runtime;
  if (pattern.kind == SemIR::SymbolicBindingPattern::Kind) {
    phase = entity_name.is_template ? BindingPhase::Template
                                    : BindingPhase::Symbolic;
  }
  // The type of the clone is the result of substitution, so the type as
  // written in the original declaration no longer describes it.
  pattern.entity_name_id = AddBindingEntityName(
      context, entity_name.name_id,
      /*type_inst_id=*/SemIR::TypeInstId::None,
      /*form_id=*/SemIR::InstId::None, entity_name.is_unused, phase);
  if (pattern.kind == SemIR::WrapperBindingPattern::Kind) {
    // Now that we're inside the binding pattern, we can use CloneInstId.
    pattern.subpattern_id =
        CloneInstId(context, specific_id, pattern.subpattern_id);
  }
  // Rebuild the binding pattern.
  return AddBindingPattern(context, SemIR::LocId(pattern_id),
                           SemIR::ExprRegionId::None,
                           SemIR::ExtractExpectedScrutineeType(
                               context.sem_ir(), new_pattern_type_id),
                           pattern)
      .pattern_id;
}

static auto ClonePatternBlock(Context& context, SemIR::SpecificId specific_id,
                              SemIR::InstBlockId inst_block_id,
                              SemIR::LocId outer_loc_id = SemIR::LocId::None)
    -> SemIR::InstBlockId;

// Makes a copy of the given pattern instruction, substituting values from a
// specific as needed. The resulting pattern behaves like a newly-created
// pattern, so is suitable for running `CalleePatternMatch` against.
//
// The recursion goes through the elements of tuple and struct patterns, and the
// pattern that a default value belongs to. If they have no location, they get
// `outer_loc_id`, that of the pattern around them.
// NOLINTNEXTLINE(misc-no-recursion)
static auto ClonePattern(Context& context, SemIR::SpecificId specific_id,
                         SemIR::InstId pattern_id,
                         SemIR::LocId outer_loc_id = SemIR::LocId::None)
    -> SemIR::InstId {
  if (!pattern_id.has_value()) {
    return SemIR::InstId::None;
  }

  // A call of the thunk can also leave out an argument with a default value.
  // The default value of an imported pattern is in the pattern's constant
  // value.
  auto default_value =
      context.insts().TryGetAs<SemIR::DefaultValuePattern>(pattern_id);
  if (!default_value) {
    default_value = context.insts().TryGetAsIfValid<SemIR::DefaultValuePattern>(
        context.constant_values().GetInstId(SemIR::GetConstantValueInSpecific(
            context.sem_ir(), specific_id, pattern_id)));
  }
  if (default_value) {
    auto loc_id = SemIR::LocId(pattern_id);
    auto subpattern_id =
        ClonePattern(context, specific_id, default_value->subpattern_id,
                     loc_id.has_value() ? loc_id : outer_loc_id);
    if (subpattern_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    return AddInst(
        context,
        SemIR::LocIdAndInst::RuntimeVerified(
            context.sem_ir(), loc_id,
            SemIR::DefaultValuePattern{
                .type_id = context.insts().Get(subpattern_id).type_id(),
                .subpattern_id = subpattern_id,
                .value_id = CloneInstId(context, specific_id,
                                        default_value->value_id)}));
  }

  auto get_type = [&](SemIR::InstId inst_id) -> SemIR::TypeId {
    return SemIR::GetTypeOfInstInSpecific(context.sem_ir(), specific_id,
                                          inst_id);
  };

  // An error about an argument can be at a tuple or struct pattern. Its
  // constant value has no location, so this keeps the pattern as declared.
  auto declared_id = pattern_id;
  if (auto var = context.insts().TryGetAs<SemIR::VarParamPattern>(pattern_id)) {
    declared_id = var->subpattern_id;
  }
  auto loc_id = context.insts().GetCanonicalLocId(declared_id).has_value()
                    ? SemIR::LocId(declared_id)
                    : outer_loc_id;

  auto pattern_const_id = SemIR::GetConstantValueInSpecific(
      context.sem_ir(), specific_id, pattern_id);
  pattern_id = context.constant_values().GetInstId(pattern_const_id);
  auto pattern = context.insts().Get(pattern_id);

  // Decompose the pattern. The forms we allow for patterns in a function
  // parameter list are currently fairly restrictive.
  // Optional var parameter pattern.
  auto [var_param, var_param_id] = context.insts().TryUnwrap(
      pattern, pattern_id, &SemIR::VarParamPattern::subpattern_id);

  // Clones the elements of a tuple or struct pattern, and then the pattern
  // itself.
  // NOLINTNEXTLINE(misc-no-recursion)
  auto clone_aggregate = [&](auto aggregate) -> SemIR::InstId {
    aggregate.type_id = get_type(pattern_id);
    // An imported pattern has no elements as declared here, only those of its
    // constant value, which already are the ones of the specific.
    if (auto declared =
            context.insts().TryGetAs<decltype(aggregate)>(declared_id)) {
      aggregate.elements_id = declared->elements_id;
    }
    aggregate.elements_id =
        ClonePatternBlock(context, specific_id, aggregate.elements_id, loc_id);
    if (aggregate.type_id == SemIR::ErrorInst::TypeId ||
        llvm::is_contained(context.inst_blocks().Get(aggregate.elements_id),
                           SemIR::ErrorInst::InstId)) {
      return SemIR::ErrorInst::InstId;
    }
    return AddInst(
        context, SemIR::LocIdAndInst::RuntimeVerified(context.sem_ir(), loc_id,
                                                      SemIR::Inst(aggregate)));
  };

  // Finally, a binding pattern, a tuple or struct pattern, or a return slot
  // pattern.
  auto new_pattern_id = SemIR::InstId::None;
  if (auto binding = pattern.TryAs<SemIR::AnyBindingPattern>()) {
    auto type_id = get_type(pattern_id);
    new_pattern_id = CloneBindingPattern(context, pattern_id, *binding, type_id,
                                         specific_id);
  } else if (auto tuple = pattern.TryAs<SemIR::TuplePattern>()) {
    new_pattern_id = clone_aggregate(*tuple);
  } else if (auto struct_pattern = pattern.TryAs<SemIR::StructPattern>()) {
    new_pattern_id = clone_aggregate(*struct_pattern);
  } else if (auto return_slot = pattern.TryAs<SemIR::ReturnSlotPattern>()) {
    new_pattern_id = CloneInstId(context, specific_id, pattern_id);
  } else {
    // The declaration of a function with an expression pattern has an error.
    CARBON_CHECK((pattern.IsOneOf<SemIR::ErrorInst, SemIR::ExprPattern>()),
                 "Unexpected pattern {0} in function signature", pattern);
    return SemIR::ErrorInst::InstId;
  }

  // Rebuild parameter.
  if (var_param && new_pattern_id != SemIR::ErrorInst::InstId) {
    new_pattern_id = RebuildPatternInst<SemIR::VarParamPattern>(
        context, var_param_id,
        {.type_id = context.insts().Get(new_pattern_id).type_id(),
         .subpattern_id = new_pattern_id});
  }

  return new_pattern_id;
}

// NOLINTNEXTLINE(misc-no-recursion)
static auto ClonePatternBlock(Context& context, SemIR::SpecificId specific_id,
                              SemIR::InstBlockId inst_block_id,
                              SemIR::LocId outer_loc_id) -> SemIR::InstBlockId {
  if (!inst_block_id.has_value()) {
    return SemIR::InstBlockId::None;
  }
  return context.inst_blocks().Transform(
      inst_block_id, [&](SemIR::InstId inst_id) {
        return ClonePattern(context, specific_id, inst_id, outer_loc_id);
      });
}

static auto CloneFunctionDecl(Context& context, SemIR::LocId loc_id,
                              SemIR::FunctionId signature_id,
                              SemIR::SpecificId signature_specific_id,
                              SemIR::FunctionId callee_id, bool build_generic)
    -> std::pair<SemIR::FunctionId, SemIR::InstId> {
  if (build_generic) {
    StartGenericDecl(context);
  }

  const auto& signature = context.functions().Get(signature_id);

  // Clone the signature.
  context.pattern_block_stack().Push();
  auto implicit_param_patterns_id = ClonePatternBlock(
      context, signature_specific_id, signature.implicit_param_patterns_id);
  auto param_patterns_id = ClonePatternBlock(context, signature_specific_id,
                                             signature.param_patterns_id);
  auto return_pattern_id =
      ClonePattern(context, signature_specific_id, signature.return_pattern_id);
  auto return_type_inst_id = CloneTypeInstId(context, signature_specific_id,
                                             signature.return_type_inst_id);
  auto return_form_inst_id = CloneInstId(context, signature_specific_id,
                                         signature.return_form_inst_id);
  auto self_param_id = FindSelfPattern(context, param_patterns_id);

  // Perform callee-side pattern matching to rebuild the parameter list.
  context.inst_block_stack().Push();
  auto match_results =
      CalleePatternMatch(context, loc_id, implicit_param_patterns_id,
                         param_patterns_id, return_pattern_id);
  auto pattern_block_id = context.pattern_block_stack().Pop();
  auto decl_block_id = context.inst_block_stack().Pop();

  // Create the `FunctionDecl` instruction.
  auto& callee = context.functions().Get(callee_id);
  auto [decl_id, function_id] = MakeFunctionDecl(
      context, loc_id, decl_block_id, build_generic,
      /*is_definition=*/true,
      SemIR::Function{
          {
              .name_id = signature.name_id,
              .parent_scope_id = callee.parent_scope_id,
              // Set by `MakeFunctionDecl`.
              .generic_id = SemIR::GenericId::None,
              .first_param_node_id = signature.first_param_node_id,
              .last_param_node_id = signature.last_param_node_id,
              .pattern_block_id = pattern_block_id,
              .implicit_param_patterns_id = implicit_param_patterns_id,
              .param_patterns_id = param_patterns_id,
              .is_extern = false,
              .extern_library_id = SemIR::LibraryNameId::None,
              .non_owning_decl_id = SemIR::InstId::None,
              // Set by `MakeFunctionDecl`.
              .first_owning_decl_id = SemIR::InstId::None,
              .return_specifier_node_id = signature.return_specifier_node_id,
              .default_value_arity = signature.default_value_arity,
          },
          {
              .call_param_patterns_id = match_results.call_param_patterns_id,
              .call_params_id = match_results.call_params_id,
              .call_param_ranges = match_results.param_ranges,
              .return_type_inst_id = return_type_inst_id,
              .return_form_inst_id = return_form_inst_id,
              .return_pattern_id = return_pattern_id,
              .evaluation_mode = signature.evaluation_mode,
              .self_param_id = self_param_id,
          }});
  context.inst_block_stack().AddInstId(decl_id);
  return {function_id, decl_id};
}

static auto HasDeclaredReturnType(Context& context,
                                  SemIR::FunctionId function_id) -> bool {
  return context.functions().Get(function_id).return_type_inst_id.has_value();
}

// A reference is returned as an address, and a value may be too. A caller that
// sees only the interface expects the result in the interface's category, even
// when the types agree. Use the thunk's return statement to initialize the new
// object, including any user copy, or to read the value from the referenced
// object.
static auto NeedsResultFormThunk(Context& context,
                                 const SemIR::Function& callee,
                                 const SemIR::Function& signature,
                                 SemIR::SpecificId signature_specific_id)
    -> bool {
  // C++ operator witnesses can use the result form of the operator itself.
  // For example, CppUnsafeDeref.Op exposes the reference from operator* even
  // though its interface declares only a result type.
  if (callee.name_id == SemIR::NameId::CppOperator) {
    return false;
  }
  auto callee_form_id = callee.GetDeclaredReturnForm(context.sem_ir());
  auto form_id =
      signature.GetDeclaredReturnForm(context.sem_ir(), signature_specific_id);
  if (!callee_form_id.has_value() || !form_id.has_value()) {
    return false;
  }
  // A reference result adapts to a new object or a value, and a value result
  // to a new object, which the thunk copies from the value.
  // TODO: Adapt a new object to a value. The thunk would return a value whose
  // object is destroyed when the thunk returns.
  bool adapts = false;
  if (context.insts().Is<SemIR::RefForm>(callee_form_id)) {
    adapts =
        context.insts().IsOneOf<SemIR::InitForm, SemIR::ValueForm>(form_id);
  } else if (context.insts().Is<SemIR::ValueForm>(callee_form_id)) {
    adapts = context.insts().Is<SemIR::InitForm>(form_id);
  }
  // Keep the existing exception for calls that can run during compilation.
  return adapts && !IsEvaluatedDuringCompilation(context.sem_ir(), callee) &&
         !IsEvaluatedDuringCompilation(context.sem_ir(), signature);
}

auto ThunkConvertsResult(Context& context, const SemIR::ThunkInfo& thunk_info)
    -> bool {
  LoadImportRef(context, thunk_info.callee_id);
  auto thunk_callee = SemIR::GetCallee(context.sem_ir(), thunk_info.callee_id);
  const auto* callee_function =
      std::get_if<SemIR::CalleeFunction>(&thunk_callee);
  if (!callee_function) {
    // The import of the callee failed, which has been diagnosed.
    return false;
  }
  const auto& callee = context.functions().Get(callee_function->function_id);
  const auto& signature = context.functions().Get(thunk_info.signature_id);
  if (IsEvaluatedDuringCompilation(context.sem_ir(), callee) ||
      IsEvaluatedDuringCompilation(context.sem_ir(), signature)) {
    // TODO: The type can differ here too. But a call to the callee can be
    // constant, and the thunk often can't run during compilation: its callee
    // may be a function that only runs at runtime, and so is the conversion
    // from `i32` to `i64`.
    return false;
  }
  auto form_id =
      signature.GetDeclaredReturnForm(context.sem_ir(), thunk_info.specific_id);
  if (form_id.has_value() && context.insts().Is<SemIR::ValueForm>(form_id)) {
    // TODO: The type can differ here too. But a converted result is a new
    // object, which ends with the call of the thunk, so the thunk can't return
    // it as a value. A direct call converts it in the caller
    // (`CallerConvertsThunkValueResult`); a call through the witness still
    // gets the thunk's conversion.
    return false;
  }
  if (!callee.return_type_inst_id.has_value() &&
      signature.GetDeclaredReturnType(context.sem_ir(),
                                      thunk_info.specific_id) ==
          GetTupleType(context, {})) {
    // The callee returns `()` without saying so.
    return false;
  }
  if (NeedsResultFormThunk(context, callee, signature,
                           thunk_info.specific_id)) {
    return true;
  }
  return !CheckFunctionReturnTypeMatches(context, callee, signature,
                                         thunk_info.specific_id,
                                         /*diagnose=*/false);
}

auto CallerConvertsThunkValueResult(Context& context,
                                    const SemIR::ThunkInfo& thunk_info)
    -> bool {
  LoadImportRef(context, thunk_info.callee_id);
  auto thunk_callee = SemIR::GetCallee(context.sem_ir(), thunk_info.callee_id);
  const auto* callee_function =
      std::get_if<SemIR::CalleeFunction>(&thunk_callee);
  if (!callee_function) {
    return false;
  }
  const auto& callee = context.functions().Get(callee_function->function_id);
  const auto& signature = context.functions().Get(thunk_info.signature_id);
  if (IsEvaluatedDuringCompilation(context.sem_ir(), callee) ||
      IsEvaluatedDuringCompilation(context.sem_ir(), signature)) {
    // As in `ThunkConvertsResult`, a call that can be constant keeps the
    // callee's type: the conversion may only run at runtime.
    return false;
  }
  auto form_id =
      signature.GetDeclaredReturnForm(context.sem_ir(), thunk_info.specific_id);
  return form_id.has_value() && context.insts().Is<SemIR::ValueForm>(form_id);
}

// Returns the arguments with which a thunk for C++ calls `callee_id`. C++
// passes `cpp_args`: one for each leaf of a tuple or struct pattern, and none
// for a pattern without elements or a compile-time parameter. The specific of
// the callee has the values of the compile-time ones, which are not deduced.
static auto MakeArgsForExportedCallee(Context& context, SemIR::LocId loc_id,
                                      SemIR::InstId callee_id,
                                      llvm::ArrayRef<SemIR::InstId> cpp_args)
    -> llvm::SmallVector<SemIR::InstId> {
  auto callee = SemIR::GetCalleeAsFunction(context.sem_ir(), callee_id);
  const auto& callee_function = context.functions().Get(callee.function_id);
  llvm::ArrayRef<SemIR::InstId> specific_args;
  if (auto specific_fn =
          context.insts().TryGetAs<SemIR::SpecificFunction>(callee_id)) {
    // Only non-member functions are exported with a specific of their own: a
    // method of a generic class gets its specific from the class, and generic
    // methods keep their export TODO.
    CARBON_CHECK(!callee_function.self_param_id.has_value(),
                 "Specific callee with `self` is not supported");
    specific_args = context.inst_blocks().Get(
        context.specifics().Get(specific_fn->specific_id).args_id);
  }

  llvm::SmallVector<SemIR::InstId> args;
  for (auto param_pattern_id :
       context.inst_blocks().GetOrEmpty(callee_function.param_patterns_id)) {
    auto pattern_id = LookThroughDefaultValue(context, param_pattern_id);
    auto const_id = context.constant_values().GetConstantInstId(pattern_id);
    if (auto binding = context.insts().TryGetAs<SemIR::SymbolicBindingPattern>(
            const_id.has_value() ? const_id : pattern_id)) {
      auto entity_name = context.entity_names().Get(binding->entity_name_id);
      args.push_back(specific_args[entity_name.bind_index().index]);
      continue;
    }
    auto num_cpp_args =
        static_cast<size_t>(CountCallParams(context, pattern_id));
    if (num_cpp_args > cpp_args.size()) {
      // This only happens after an error, see below.
      break;
    }
    auto result =
        ThunkPatternMatch(context, loc_id, callee.resolved_specific_id,
                          {pattern_id}, cpp_args.take_front(num_cpp_args));
    args.append(result.syntactic_args);
    cpp_args = cpp_args.drop_front(num_cpp_args);
  }
  // An imported pattern with an error doesn't show its elements, so there can
  // be too few or too many arguments.
  llvm::append_range(args, cpp_args);
  return args;
}

auto PerformThunkCall(Context& context, SemIR::LocId loc_id,
                      SemIR::FunctionId function_id,
                      SemIR::SpecificId specific_id,
                      llvm::ArrayRef<SemIR::InstId> param_pattern_ids,
                      llvm::ArrayRef<SemIR::InstId> call_arg_ids,
                      SemIR::InstId callee_id,
                      SemIR::TypeId override_self_type_id) -> SemIR::InstId {
  auto& function = context.functions().Get(function_id);

  auto [args_vec, ignored_call_args] = ThunkPatternMatch(
      context, loc_id, specific_id, param_pattern_ids, call_arg_ids);
  if (function.special_function_kind ==
      SemIR::Function::SpecialFunctionKind::CppThunk) {
    args_vec = MakeArgsForExportedCallee(context, loc_id, callee_id, args_vec);
  }
  llvm::ArrayRef<SemIR::InstId> args = args_vec;

  if (override_self_type_id.has_value()) {
    args_vec.front() = UnsafeUndoConvert(context, loc_id, args_vec.front(),
                                         override_self_type_id);
  }

  // If we have a self parameter, form `self.<callee_id>` if needed.
  // When calling a C++ constructor to implement `Copy`, or calling a C++
  // non-method operator to implement a Carbon operator, the interface has a
  // `self` parameter but C++ models that parameter as an explicit argument
  // instead, so add the `self` to the argument list instead in that case.
  if (function.self_param_id.has_value() &&
      !IsCppConstructorOrNonMethod(context, callee_id)) {
    callee_id = PerformCompoundMemberAccess(context, loc_id,
                                            args.consume_front(), callee_id);
  }

  // We treat this as an operator call because it's a call that's synthesized
  // by the toolchain, not written by the user.
  return PerformCall(context, loc_id, callee_id, args,
                     /*is_desugared=*/true);
}

// Build a call to a function that forwards the arguments of the enclosing
// function, for use when constructing a thunk. `param_pattern_ids` contains the
// parameter patterns of `function_id`. If `override_self_type_id` is not
// `None`, `callee_id` refers to a virtual function override declared in the
// given type. If `scope_specific_id` is not `None`, it is the specific of the
// callee's enclosing scope to call the callee in. Otherwise, if
// `callee_specific_id` is not `None`, the callee is called with that specific
// instead of deducing one from the arguments. An alias's value, as in
// `alias Get = Box(T).Get32;` in a generic `impl`, already names the callee in
// its specific, and is named as is.
static auto BuildThunkCall(Context& context, SemIR::FunctionId function_id,
                           SemIR::InstId callee_id,
                           llvm::ArrayRef<SemIR::InstId> param_pattern_ids,
                           llvm::ArrayRef<SemIR::InstId> call_arg_ids,
                           SemIR::TypeId override_self_type_id,
                           SemIR::SpecificId scope_specific_id,
                           SemIR::SpecificId callee_specific_id)
    -> SemIR::InstId {
  auto& function = context.functions().Get(function_id);

  // Build a `NameRef` naming the callee, and a `SpecificConstant` if needed.
  auto loc_id = SemIR::LocId(callee_id);
  auto callee_type = context.types().GetAs<SemIR::FunctionType>(
      context.insts().Get(callee_id).type_id());
  if (scope_specific_id.has_value()) {
    // The callee has no generic parameters of its own, so the specific of its
    // scope determines its specific.
    callee_specific_id = SemIR::SpecificId::None;
  } else {
    scope_specific_id = callee_type.specific_id;
    // An alias's value, as for `alias Get = Box(T).Get32;` in a generic
    // `impl`, already names the callee in its specific: its type is symbolic
    // in the `impl`'s generic, not in the callee's scope. Only the callee's
    // own declaration is named in the specific of its scope.
    if (scope_specific_id.has_value()) {
      auto type_const_id = context.types().GetConstantId(
          context.insts().GetAttachedType(callee_id));
      if (type_const_id.is_symbolic()) {
        auto generic_id = context.constant_values()
                              .GetSymbolicConstant(type_const_id)
                              .generic_id;
        if (generic_id.has_value() &&
            generic_id !=
                context.specifics().Get(scope_specific_id).generic_id) {
          scope_specific_id = SemIR::SpecificId::None;
        }
      }
    }
  }
  callee_id = BuildNameRef(context, loc_id, function.name_id, callee_id,
                           scope_specific_id);
  if (callee_specific_id.has_value()) {
    callee_id = GetOrAddInst<SemIR::SpecificFunction>(
        context, loc_id,
        {.type_id =
             GetSingletonType(context, SemIR::SpecificFunctionType::TypeInstId),
         .callee_id = callee_id,
         .specific_id = callee_specific_id});
  }

  return PerformThunkCall(context, loc_id, function_id, SemIR::SpecificId::None,
                          param_pattern_ids, call_arg_ids, callee_id,
                          override_self_type_id);
}

static auto StartThunkFunctionDefinition(Context& context,
                                         SemIR::FunctionId function_id,
                                         SemIR::InstId thunk_id,
                                         SemIR::InstId callee_id) {
  // The check below produces diagnostics referring to the signature, so also
  // note the callee.
  Diagnostics::ContextScope diagnostic_context(
      &context.emitter(), [&](DiagnosticBuilder& builder) {
        CARBON_DIAGNOSTIC_LABEL(ThunkCallee,
                                "while building thunk calling this function");
        builder.Attach(callee_id, ThunkCallee);
      });

  StartFunctionDefinition(context, thunk_id, function_id);
}

// Given a declaration of a thunk and the function that it should call, build
// the thunk body.
static auto BuildThunkDefinition(Context& context,
                                 SemIR::FunctionId signature_id,
                                 SemIR::FunctionId function_id,
                                 SemIR::InstId thunk_id,
                                 SemIR::InstId callee_id,
                                 SemIR::TypeId override_self_type_id) -> void {
  StartThunkFunctionDefinition(context, function_id, thunk_id, callee_id);

  // The checks below produce diagnostics pointing at the callee, so also note
  // the signature.
  Diagnostics::ContextScope diagnostic_context(
      &context.emitter(), [&](DiagnosticBuilder& builder) {
        CARBON_DIAGNOSTIC_LABEL(
            ThunkSignature,
            "while building thunk to match the signature of this function");
        builder.Attach(
            context.functions().Get(signature_id).first_owning_decl_id,
            ThunkSignature);
      });

  const auto& function = context.functions().Get(function_id);
  llvm::ArrayRef<SemIR::InstId> param_pattern_ids;
  if (function.param_patterns_id.has_value()) {
    param_pattern_ids = context.inst_blocks().Get(function.param_patterns_id);
  }
  auto call_param_ids = context.inst_blocks().Get(function.call_params_id);

  auto call_id = BuildThunkCall(
      context, function_id, callee_id, param_pattern_ids, call_param_ids,
      override_self_type_id, /*scope_specific_id=*/SemIR::SpecificId::None,
      /*callee_specific_id=*/SemIR::SpecificId::None);
  if (HasDeclaredReturnType(context, function_id)) {
    BuildReturnWithExpr(context, SemIR::LocId(callee_id), call_id);
  } else {
    DiscardExpr(context, call_id);
    BuildReturnWithNoExpr(context, SemIR::LocId(callee_id));
  }

  FinishFunctionDefinition(context, function_id);
}

auto BuildThunkDefinitionForExport(
    Context& context, SemIR::FunctionId thunk_function_id,
    SemIR::FunctionId callee_function_id, SemIR::InstId thunk_id,
    SemIR::InstId callee_id, SemIR::SpecificId scope_specific_id,
    bool export_as_constructor, SemIR::SpecificId callee_specific_id) -> void {
  auto& thunk_function = context.functions().Get(thunk_function_id);
  auto& callee_function = context.functions().Get(callee_function_id);

  StartThunkFunctionDefinition(context, thunk_function_id, thunk_id, callee_id);

  const bool thunk_has_return_param =
      callee_function.return_type_inst_id != SemIR::TypeInstId::None;

  llvm::ArrayRef<SemIR::InstId> param_pattern_ids;
  if (thunk_function.param_patterns_id.has_value()) {
    param_pattern_ids =
        context.inst_blocks().Get(thunk_function.param_patterns_id);
  }
  llvm::ArrayRef<SemIR::InstId> call_param_ids(
      context.inst_blocks().Get(thunk_function.call_params_id));

  // If the thunk has an explicit output parameter, it is not passed to the
  // callee function. The output parameter is normally last, but comes first
  // for constructors.
  auto out_param_id = SemIR::InstId::None;
  if (thunk_has_return_param) {
    if (export_as_constructor) {
      param_pattern_ids.consume_front();
      out_param_id = call_param_ids.consume_front();
    } else {
      param_pattern_ids.consume_back();
      out_param_id = call_param_ids.consume_back();
    }
  }

  auto call_id = BuildThunkCall(context, thunk_function_id, callee_id,
                                param_pattern_ids, call_param_ids,
                                /*override_self_type_id=*/SemIR::TypeId::None,
                                scope_specific_id, callee_specific_id);
  if (out_param_id.has_value()) {
    SemIR::LocId loc_id(out_param_id);
    auto init_id = InitializeExisting(context, loc_id, out_param_id, call_id,
                                      /*for_return=*/true);
    AddInst(context, loc_id,
            SemIR::Assign{
                .lhs_id = out_param_id,
                .rhs_id = init_id,
            });
  } else {
    DiscardExpr(context, call_id);
  }

  BuildReturnWithNoExpr(context, SemIR::LocId(callee_id));

  FinishFunctionDefinition(context, thunk_function_id);
}

auto BuildThunkDefinition(Context& context,
                          DeferredDefinitionWorklist::DefineThunk&& task)
    -> void {
  context.scope_stack().Restore(std::move(task.scope));

  BuildThunkDefinition(context, task.info.signature_id, task.info.function_id,
                       task.info.decl_id, task.info.callee_id,
                       task.info.override_self_type_id);

  context.scope_stack().Pop();
}

// A value or a new object can't stand in for a reference: the caller may write
// through the reference, or expect it to name an object that outlives the
// call. Diagnoses that mismatch and returns true if it was found.
static auto DiagnoseNonReferenceForReferenceResult(
    Context& context, const SemIR::Function& callee,
    const SemIR::Function& signature, SemIR::SpecificId signature_specific_id)
    -> bool {
  if (callee.name_id == SemIR::NameId::CppOperator) {
    return false;
  }
  auto callee_form_id = callee.GetDeclaredReturnForm(context.sem_ir());
  auto form_id =
      signature.GetDeclaredReturnForm(context.sem_ir(), signature_specific_id);
  if (!callee_form_id.has_value() || !form_id.has_value() ||
      !context.insts().Is<SemIR::RefForm>(form_id) ||
      context.insts().Is<SemIR::RefForm>(callee_form_id)) {
    return false;
  }
  // An earlier error, such as an unsupported deduced return type, is already
  // diagnosed.
  if (callee.GetDeclaredReturnType(context.sem_ir()) ==
          SemIR::ErrorInst::TypeId ||
      signature.GetDeclaredReturnType(context.sem_ir(),
                                      signature_specific_id) ==
          SemIR::ErrorInst::TypeId) {
    return false;
  }
  CARBON_DIAGNOSTIC(ImplReturnsNonReference, Error,
                    "implementation must return a reference, as the interface "
                    "declares");
  CARBON_DIAGNOSTIC_LABEL(ImplReturnsNonReferenceInterface,
                          "the interface's function returns a reference here");
  context.emitter()
      .Build(callee.latest_decl_id(), ImplReturnsNonReference)
      .Attach(signature.first_owning_decl_id, ImplReturnsNonReferenceInterface)
      .Emit();
  return true;
}

auto BuildThunk(Context& context, SemIR::FunctionId signature_id,
                SemIR::SpecificId signature_specific_id,
                SemIR::TypeId override_self_type_id, SemIR::InstId callee_id,
                bool defer_definition) -> SemIR::InstId {
  auto callee = SemIR::GetCalleeAsFunction(context.sem_ir(), callee_id);

  if (!override_self_type_id.has_value() &&
      DiagnoseNonReferenceForReferenceResult(
          context, context.functions().Get(callee.function_id),
          context.functions().Get(signature_id), signature_specific_id)) {
    return SemIR::ErrorInst::InstId;
  }

  // Matching result types alone don't make a reference and a new
  // object interchangeable.
  bool adapt_result_form =
      !override_self_type_id.has_value() &&
      NeedsResultFormThunk(context, context.functions().Get(callee.function_id),
                           context.functions().Get(signature_id),
                           signature_specific_id);

  // Check whether we can use the given function without a thunk.
  if (!adapt_result_form && !override_self_type_id.has_value() &&
      context.functions().Get(callee.function_id).special_function_kind !=
          SemIR::Function::SpecialFunctionKind::HasCppThunk &&
      CheckFunctionTypeMatches(
          context, context.functions().Get(callee.function_id),
          context.functions().Get(signature_id), signature_specific_id,
          /*check_syntax=*/false, /*diagnose=*/false)) {
    return callee_id;
  }

  // From P3763:
  //   If the function in the interface does not have a return type, the
  //   program is invalid if the function in the impl specifies a return type.
  //
  // Call into the redeclaration checking logic to produce a suitable error.
  //
  // TODO: Consider a different rule: always use an explicit return type for the
  // thunk, and always convert the result of the wrapped call to the return type
  // of the thunk.
  if (!HasDeclaredReturnType(context, signature_id) &&
      HasDeclaredReturnType(context, callee.function_id) &&
      context.functions().Get(callee.function_id).name_id !=
          SemIR::NameId::CppOperator) {
    bool success = CheckFunctionReturnTypeMatches(
        context, context.functions().Get(callee.function_id),
        context.functions().Get(signature_id), signature_specific_id);
    CARBON_CHECK(!success, "Return type unexpectedly matches");
    return SemIR::ErrorInst::InstId;
  }

  // Adapting the result form requires a forwarding call. P3763
  // forbids wrapping an implementation with a `var` parameter because
  // the forwarding call would always copy the argument into it.
  // TODO: Check the other kinds of impl thunks that copy parameters.
  if (adapt_result_form) {
    const auto& impl = context.functions().Get(callee.function_id);
    llvm::SmallVector<SemIR::InstId> worklist;
    auto add_patterns = [&](SemIR::InstBlockId patterns_id) {
      llvm::append_range(
          worklist,
          llvm::reverse(context.inst_blocks().GetOrEmpty(patterns_id)));
    };
    add_patterns(impl.param_patterns_id);
    while (!worklist.empty()) {
      auto pattern_id =
          LookThroughDefaultValue(context, worklist.pop_back_val());
      add_patterns(GetAggregatePatternElements(context, pattern_id));
      if (GetFullParamPatternKind(context, pattern_id) ==
          ParamPatternKind::Var) {
        CARBON_DIAGNOSTIC(ImplThunkVarParam, Error,
                          "cannot adapt an implementation with a `var` "
                          "parameter to the interface signature");
        CARBON_DIAGNOSTIC_LABEL(ImplThunkVarParamHere,
                                "adapting to this signature would copy the "
                                "argument into the `var` parameter");
        context.emitter()
            .Build(pattern_id, ImplThunkVarParam)
            .Attach(context.functions().Get(signature_id).first_owning_decl_id,
                    ImplThunkVarParamHere)
            .Emit();
        return SemIR::ErrorInst::InstId;
      }
    }
  }

  // Create a scope for the function's parameters and generic parameters.
  context.scope_stack().PushForDeclName();

  // We can't use the function directly. Build a thunk.
  // TODO: Before building the thunk, check for and diagnose any reasons why
  // that would fail. Diagnostics emitted while building the thunk aren't
  // meaningful to users, because they point to errors in code that the user
  // didn't write (and doesn't have a correct location).
  // A thunk whose signature and callee depend on no generic parameter is
  // concrete, though it may be built in a generic, such as for a witness of a
  // concrete type that a generic function looks up. That witness is cached
  // and used by concrete code too, so the thunk is not made generic over the
  // enclosing generic's parameters.
  bool build_generic =
      !context.constant_values().Get(callee_id).is_concrete() ||
      (signature_specific_id.has_value() &&
       llvm::any_of(
           context.inst_blocks().Get(
               context.specifics().Get(signature_specific_id).args_id),
           [&](SemIR::InstId arg_id) {
             return !context.constant_values().Get(arg_id).is_concrete();
           }));
  auto [function_id, thunk_inst_id] = CloneFunctionDecl(
      context, SemIR::LocId(callee_id), signature_id, signature_specific_id,
      callee.function_id, build_generic);

  auto thunk_id = context.sem_ir().thunks().Add(
      {.callee_id = callee_id,
       .signature_id = signature_id,
       .specific_id = signature_specific_id,
       .override_self_type_id = override_self_type_id});

  // Track that this function is a thunk.
  auto& function = context.functions().Get(function_id);
  function.SetThunk(thunk_id);
  if (override_self_type_id.has_value()) {
    // The thunk takes the place of the override in the vtable, where it gets
    // its index. No other thunk is in a vtable, even if its callee is.
    function.virtual_modifier =
        context.functions().Get(callee.function_id).virtual_modifier;
  }

  if (defer_definition) {
    // Register the thunk to be defined when we reach the end of the enclosing
    // deferred definition scope, for example an `impl` or `class` definition,
    // as if the thunk's body were written inline in this location.
    context.deferred_definition_worklist().SuspendThunkAndPush(
        context, {
                     .signature_id = signature_id,
                     .function_id = function_id,
                     .decl_id = thunk_inst_id,
                     .callee_id = callee_id,
                     .override_self_type_id = override_self_type_id,
                 });
  } else {
    BuildThunkDefinition(context, signature_id, function_id, thunk_inst_id,
                         callee_id, override_self_type_id);
    context.scope_stack().Pop();
  }

  return thunk_inst_id;
}

auto BuildDestroyThunk(Context& context, SemIR::LocId loc_id,
                       const SemIR::Class& class_info) -> SemIR::FunctionId {
  // Create a new function declaration.
  auto thunk_name_id = SemIR::NameId::ForIdentifier(
      context.identifiers().Add("__destroy_thunk"));
  auto [thunk_inst_id, thunk_function_id] =
      MakeGeneratedFunctionDecl(context, loc_id,
                                {.parent_scope_id = class_info.scope_id,
                                 .name_id = thunk_name_id,
                                 .self_type_id = class_info.self_type_id});

  auto& thunk_function = context.functions().Get(thunk_function_id);
  thunk_function.SetThunk(SemIR::ThunkId::None);

  context.scope_stack().PushForDeclName();
  StartFunctionDefinition(context, thunk_inst_id, thunk_function_id);

  // Get `self` arg.
  auto params = context.inst_blocks().Get(thunk_function.call_params_id);
  auto self_inst_id = params[0];

  // Build the function body. This runs only the class's own `DestroyImpl.Op`
  // on `self`. The C++ destructor that calls this thunk goes on to destroy the
  // fields and base class of the object, so they must not be destroyed here.
  auto destroy_inst_id = BuildUnaryOperator(
      context, loc_id, {.interface_name = CoreIdentifier::DestroyImpl},
      self_inst_id);
  DiscardExpr(context, destroy_inst_id);
  BuildReturnWithNoExpr(context, loc_id);

  FinishFunctionDefinition(context, thunk_function_id);
  context.scope_stack().Pop();

  return thunk_function_id;
}

}  // namespace Carbon::Check
