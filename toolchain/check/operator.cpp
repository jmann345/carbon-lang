// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/operator.h"

#include <optional>

#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/call.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/name_scope.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Returns the `Op` function for the specified operator.
static auto GetOperatorOpFunction(Context& context, SemIR::LocId loc_id,
                                  Operator op) -> SemIR::InstId {
  auto implicit_loc_id = context.insts().GetLocIdForDesugaring(loc_id);

  // Look up the interface, and pass it any generic arguments.
  // TODO: Improve diagnostics when the found `interface_id` isn't callable.
  auto interface_id =
      LookupNameInCore(context, implicit_loc_id, op.interface_name);
  if (!op.interface_args_ref.empty()) {
    interface_id = PerformCall(context, implicit_loc_id, interface_id,
                               op.interface_args_ref);
  }

  // Look up the interface member.
  auto op_name_id = context.core_identifiers().AddNameId(op.op_name);
  return PerformMemberAccess(context, implicit_loc_id, interface_id,
                             op_name_id);
}

// Returns whether the instruction is a C++ class type. Assumes the argument is
// in canonical form and does not look through the constant value.
static auto IsCppClassType(Context& context, SemIR::InstId inst_id) -> bool {
  auto class_type = context.insts().TryGetAs<SemIR::ClassType>(inst_id);
  if (!class_type) {
    // Not a class.
    return false;
  }

  SemIR::NameScopeId class_scope_id =
      context.classes().Get(class_type->class_id).scope_id;
  return class_scope_id.has_value() &&
         context.name_scopes().Get(class_scope_id).is_cpp_scope();
}

// Returns whether the instruction is a value of C++ class type.
static auto HasCppClassType(Context& context, SemIR::InstId inst_id) -> bool {
  return IsCppClassType(context, context.types().GetTypeInstId(
                                     context.insts().Get(inst_id).type_id()));
}

auto BuildUnaryOperator(Context& context, SemIR::LocId loc_id, Operator op,
                        SemIR::InstId operand_id, bool diagnose,
                        Diagnoser missing_impl_diagnostic) -> SemIR::InstId {
  if (operand_id == SemIR::ErrorInst::InstId) {
    // Exit early for errors, which prevent forming an `Op` function.
    return SemIR::ErrorInst::InstId;
  }

  // For unary operators with a C++ class as the operand, try to import and call
  // the C++ operator.
  // TODO: Change impl lookup instead. See
  // https://github.com/carbon-language/carbon-lang/blob/db0a00d713015436844c55e7ac190a0f95556499/toolchain/check/operator.cpp#L76
  if (HasCppClassType(context, operand_id) ||
      llvm::any_of(op.interface_args_ref, [&](SemIR::InstId arg_id) {
        return IsCppClassType(context, arg_id);
      })) {
    if (auto cpp_op_fn_id =
            LookupCppOperator(context, loc_id, op, {operand_id});
        cpp_op_fn_id.has_value()) {
      return PerformCall(context, loc_id, cpp_op_fn_id, {operand_id},
                         /*is_desugared=*/true);
    }
  }

  // Look up the operator function.
  auto op_fn_id = GetOperatorOpFunction(context, loc_id, op);

  // Form `operand.(Op)`.
  auto bound_op_id = PerformCompoundMemberAccess(
      context, loc_id, operand_id, op_fn_id, diagnose, missing_impl_diagnostic);
  if (bound_op_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  // Form `bound_op()`.
  return PerformCall(context, loc_id, bound_op_id, {},
                     /*is_desugared=*/true);
}

auto HasTrivialDestruction(Context& context, SemIR::LocId loc_id,
                           SemIR::TypeId type_id) -> std::optional<bool> {
  auto trivial_destroy_id =
      GetCoreInterfaceId(context, loc_id, CoreIdentifier::TrivialDestroyImpl);
  if (!trivial_destroy_id.has_value()) {
    return std::nullopt;
  }

  // TODO: replace with a no-op implementation when we support closed overload
  // sets
  auto interface_type_id =
      GetInterfaceType(context, trivial_destroy_id, SemIR::SpecificId::None)
          .AsConstantId();
  auto type_const_id = context.types().GetConstantId(type_id);
  // Impl lookup for a symbolic type succeeds without a final witness, because
  // only a specific can tell whether the type has trivial destruction. So a
  // symbolic type always gets the call, which is resolved in each specific.
  if (!type_const_id.is_concrete()) {
    return false;
  }
  auto impls_trivial_destroy =
      LookupImplWitness(context, loc_id, type_const_id, interface_type_id);
  return impls_trivial_destroy.has_value() &&
         !impls_trivial_destroy.has_error_value();
}

auto NeedsDestruction(Context& context, SemIR::LocId loc_id,
                      SemIR::TypeId type_id) -> bool {
  auto type_inst =
      context.types().GetAsInst(context.types().GetUnqualifiedType(type_id));
  if (!type_inst.IsOneOf<SemIR::ClassType, SemIR::TupleType, SemIR::StructType,
                         SemIR::ArrayType>()) {
    return false;
  }
  if (auto class_type = type_inst.TryAs<SemIR::ClassType>()) {
    // Numbers are classes too, and most of the values that are passed by copy.
    // Don't look up and import an interface for each file that uses one.
    if (SemIR::NumericTypeLiteralInfo::GetClassKind(context.sem_ir(),
                                                    *class_type) !=
        SemIR::NumericTypeLiteralInfo::None) {
      return false;
    }
  }
  if (auto tuple = type_inst.TryAs<SemIR::TupleType>();
      tuple && context.inst_blocks().Get(tuple->type_elements_id).empty()) {
    return false;
  }
  // Without the prelude's interface, there is no `impl` to call either.
  return TryLookupNameInCore(context, loc_id,
                             CoreIdentifier::TrivialDestroyImpl)
             .has_value() &&
         !HasTrivialDestruction(context, loc_id, type_id).value_or(true);
}

auto BuildSelfDestructCall(Context& context, SemIR::InstId object_id)
    -> SemIR::InstId {
  auto loc_id = context.insts().GetLocIdForDesugaring(object_id);
  auto is_trivial = HasTrivialDestruction(
      context, loc_id, context.insts().Get(object_id).type_id());
  if (!is_trivial) {
    return SemIR::ErrorInst::InstId;
  }
  if (*is_trivial) {
    return SemIR::InstId::None;
  }

  return PerformCall(
      context, loc_id,
      LookupNameInCore(context, loc_id, CoreIdentifier::SelfDestruct),
      {object_id}, /*is_desugared=*/true);
}

auto BuildBinaryOperator(Context& context, SemIR::LocId loc_id, Operator op,
                         SemIR::InstId lhs_id, SemIR::InstId rhs_id,
                         bool diagnose, Diagnoser missing_impl_diagnostic)
    -> SemIR::InstId {
  if (lhs_id == SemIR::ErrorInst::InstId) {
    // Exit early for errors, which prevent forming an `Op` function.
    return SemIR::ErrorInst::InstId;
  }

  // For binary operators with a C++ class as at least one of the operands, try
  // to import and call the C++ operator.
  // TODO: Instead of hooking this here, change impl lookup, so that a generic
  // constraint such as `T: Core.Add` is satisfied by C++ class types that are
  // addable. See
  // https://github.com/carbon-language/carbon-lang/pull/5996/files/5d01fa69511b76f87efbc0387f5e40abcf4c911a#r2308666348
  // and
  // https://github.com/carbon-language/carbon-lang/pull/5996/files/5d01fa69511b76f87efbc0387f5e40abcf4c911a#r2308664536
  if (HasCppClassType(context, lhs_id) || HasCppClassType(context, rhs_id) ||
      llvm::any_of(op.interface_args_ref, [&](SemIR::InstId arg_id) {
        return IsCppClassType(context, arg_id);
      })) {
    if (auto cpp_op_fn_id =
            LookupCppOperator(context, loc_id, op, {lhs_id, rhs_id});
        cpp_op_fn_id.has_value()) {
      return PerformCall(context, loc_id, cpp_op_fn_id, {lhs_id, rhs_id},
                         /*is_desugared=*/true);
    }
  }

  // Look up the operator function.
  auto op_fn_id = GetOperatorOpFunction(context, loc_id, op);

  // Form `lhs.(Op)`.
  auto bound_op_id = PerformCompoundMemberAccess(
      context, loc_id, lhs_id, op_fn_id, diagnose, missing_impl_diagnostic);
  if (bound_op_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  // Form `bound_op(rhs)`.
  return PerformCall(context, loc_id, bound_op_id, {rhs_id},
                     /*is_desugared=*/true);
}

// Looks up the impl witnesses for `self_type_id` implementing
// `Core.<interface_name>(arg_type_id)` without diagnosing, or returns nullopt
// where the question has no answer (see `OperatorImplProbe::NotAnswered`).
static auto LookupOperatorImplWitnesses(Context& context, SemIR::LocId loc_id,
                                        CoreIdentifier interface_name,
                                        SemIR::TypeId self_type_id,
                                        SemIR::TypeId arg_type_id)
    -> std::optional<SemIR::InstBlockIdOrError> {
  if (OperandDependence(context.sem_ir(), self_type_id) ==
          SemIR::ConstantDependence::Template ||
      OperandDependence(context.sem_ir(), arg_type_id) ==
          SemIR::ConstantDependence::Template) {
    return std::nullopt;
  }
  auto interface_inst_id = TryLookupNameInCore(context, loc_id, interface_name);
  if (!interface_inst_id.has_value()) {
    return std::nullopt;
  }
  auto generic_interface =
      context.types().TryGetAs<SemIR::GenericInterfaceType>(
          context.insts().Get(interface_inst_id).type_id());
  if (!generic_interface ||
      generic_interface->enclosing_specific_id.has_value()) {
    return std::nullopt;
  }
  const auto& interface =
      context.interfaces().Get(generic_interface->interface_id);
  if (!interface.generic_id.has_value()) {
    return std::nullopt;
  }
  auto bindings = context.inst_blocks().Get(
      context.generics().Get(interface.generic_id).bindings_id);
  if (bindings.size() != 1 ||
      context.insts().Get(bindings[0]).type_id() != SemIR::TypeType::TypeId) {
    return std::nullopt;
  }

  context.inst_block_stack().Push();
  SemIR::InstId args[] = {context.types().GetTypeInstId(arg_type_id)};
  auto specific_id = MakeSpecific(context, loc_id, interface.generic_id, args);
  auto facet_type_const_id = EvalOrAddInst<SemIR::FacetType>(
      context, loc_id,
      FacetTypeFromInterface(context, generic_interface->interface_id,
                             specific_id));
  auto result = LookupImplWitness(context, loc_id,
                                  context.types().GetConstantId(self_type_id),
                                  facet_type_const_id, /*diagnose=*/false);
  context.inst_block_stack().PopAndDiscard();
  return result;
}

auto ProbeBinaryOperatorImpl(Context& context, SemIR::LocId loc_id,
                             CoreIdentifier interface_name,
                             SemIR::TypeId self_type_id,
                             SemIR::TypeId arg_type_id) -> OperatorImplProbe {
  auto result = LookupOperatorImplWitnesses(context, loc_id, interface_name,
                                            self_type_id, arg_type_id);
  if (!result) {
    return OperatorImplProbe::NotAnswered;
  }
  return result->has_value() && !result->has_error_value()
             ? OperatorImplProbe::Found
             : OperatorImplProbe::Missing;
}

auto IsOperatorImplCoreBlanket(Context& context, SemIR::LocId loc_id,
                               CoreIdentifier interface_name,
                               SemIR::TypeId self_type_id,
                               SemIR::TypeId arg_type_id, bool const_self)
    -> bool {
  auto result = LookupOperatorImplWitnesses(context, loc_id, interface_name,
                                            self_type_id, arg_type_id);
  if (!result || !result->has_value() || result->has_error_value()) {
    return false;
  }
  auto witnesses = context.inst_blocks().Get(result->inst_block_id());
  if (witnesses.size() != 1) {
    return false;
  }
  auto witness = context.insts().TryGetAs<SemIR::ImplWitness>(
      context.constant_values().GetConstantInstId(witnesses[0]));
  if (!witness) {
    return false;
  }
  auto table = context.insts().TryGetAs<SemIR::ImplWitnessTable>(
      witness->witness_table_id);
  if (!table || !table->impl_id.has_value()) {
    return false;
  }
  const auto& impl = context.impls().Get(table->impl_id);
  // Any file can hold the prelude's impls, as imports.
  if (SemIR::GetCanonicalFileAndInstId(&context.sem_ir(), impl.first_decl_id())
          .first->package_id() != PackageNameId::Core) {
    return false;
  }
  auto self_inst_id = context.constant_values().GetConstantInstId(impl.self_id);
  if (const_self) {
    auto const_type =
        context.insts().TryGetAsIfValid<SemIR::ConstType>(self_inst_id);
    if (!const_type) {
      return false;
    }
    self_inst_id =
        context.constant_values().GetConstantInstId(const_type->inner_id);
  }
  return self_inst_id.has_value() &&
         (context.insts().Is<SemIR::FacetAccessType>(self_inst_id) ||
          context.insts().Is<SemIR::SymbolicBinding>(self_inst_id));
}

}  // namespace Carbon::Check
