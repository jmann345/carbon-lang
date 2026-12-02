// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/operator.h"

#include <cstdint>
#include <optional>

#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/call.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/core_interface.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/interface.h"
#include "toolchain/sem_ir/name_scope.h"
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
                        DiagnosticContextFn missing_impl_diagnostic_context)
    -> SemIR::InstId {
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
  auto bound_op_id =
      PerformCompoundMemberAccess(context, loc_id, operand_id, op_fn_id,
                                  diagnose, missing_impl_diagnostic_context);
  if (bound_op_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  // Form `bound_op()`.
  return PerformCall(context, loc_id, bound_op_id, {},
                     /*is_desugared=*/true);
}

auto BuildSelfDestructCall(Context& context, SemIR::InstId object_id)
    -> SemIR::InstId {
  return BuildUnaryOperator(context,
                            context.insts().GetLocIdForDesugaring(object_id),
                            {.interface_name = CoreIdentifier::Destroy,
                             .op_name = CoreIdentifier::SelfDestruct},
                            object_id);
}

auto BuildBinaryOperator(Context& context, SemIR::LocId loc_id, Operator op,
                         SemIR::InstId lhs_id, SemIR::InstId rhs_id,
                         bool diagnose,
                         DiagnosticContextFn missing_impl_diagnostic_context)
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
  auto bound_op_id =
      PerformCompoundMemberAccess(context, loc_id, lhs_id, op_fn_id, diagnose,
                                  missing_impl_diagnostic_context);
  if (bound_op_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  // Form `bound_op(rhs)`.
  return PerformCall(context, loc_id, bound_op_id, {rhs_id},
                     /*is_desugared=*/true);
}

static auto IsCoreAssignWithInFile(const SemIR::File& sem_ir,
                                   SemIR::InterfaceId interface_id) -> bool {
  if (!interface_id.has_value()) {
    return false;
  }
  const auto& interface = sem_ir.interfaces().Get(interface_id);
  return interface.core_interface == SemIR::CoreInterface::AssignWith &&
         sem_ir.name_scopes().IsCorePackage(interface.parent_scope_id) &&
         interface.name_id.AsIdentifierId().has_value();
}

// Returns whether the current file or any imported file could provide a Carbon
// `Core.AssignWith` impl or symbolic constraint. This check is read-only and
// does not materialize any `Core` imports, avoiding unnecessary prelude loading
// in files that never use `Core.AssignWith`.
static auto MayHaveAssignWithImpl(Context& context) -> bool {
  for (const auto& interface : context.interfaces().values()) {
    if (interface.core_interface == SemIR::CoreInterface::AssignWith &&
        context.name_scopes().IsCorePackage(interface.parent_scope_id) &&
        interface.name_id.AsIdentifierId().has_value()) {
      return true;
    }
  }
  for (const auto& import_ir : context.import_irs().values()) {
    if (import_ir.sem_ir == nullptr) {
      continue;
    }
    const auto& import_sem_ir = *import_ir.sem_ir;
    for (auto [_, impl] : import_sem_ir.impls().enumerate()) {
      if (IsCoreAssignWithInFile(import_sem_ir, impl.interface.interface_id)) {
        return true;
      }
    }
  }
  return false;
}

enum class AssignWithLookupResult : uint8_t {
  Found,
  NotFound,
  Error,
};

// Probes whether `lhs_type_id` implements `Core.AssignWith(rhs_type_id)`
// without diagnosing lookup failure.
static auto ProbeAssignWithImpl(Context& context, SemIR::LocId loc_id,
                                SemIR::TypeId lhs_type_id,
                                SemIR::TypeId rhs_type_id)
    -> AssignWithLookupResult {
  auto interface_inst_id =
      TryLookupNameInCore(context, loc_id, CoreIdentifier::AssignWith);
  if (!interface_inst_id.has_value()) {
    return AssignWithLookupResult::NotFound;
  }
  auto generic_interface =
      context.types().TryGetAs<SemIR::GenericInterfaceType>(
          context.insts().Get(interface_inst_id).type_id());
  if (!generic_interface ||
      generic_interface->enclosing_specific_id.has_value()) {
    return AssignWithLookupResult::NotFound;
  }
  const auto& interface =
      context.interfaces().Get(generic_interface->interface_id);
  if (!interface.generic_id.has_value()) {
    return AssignWithLookupResult::NotFound;
  }
  auto bindings = context.inst_blocks().Get(
      context.generics().Get(interface.generic_id).bindings_id);
  if (bindings.size() != 1 ||
      context.insts().Get(bindings[0]).type_id() != SemIR::TypeType::TypeId) {
    return AssignWithLookupResult::NotFound;
  }

  context.inst_block_stack().Push();
  SemIR::InstId args[] = {context.types().GetTypeInstId(rhs_type_id)};
  auto specific_id = MakeSpecific(context, loc_id, interface.generic_id, args);
  auto facet_type_const_id = EvalOrAddInst<SemIR::FacetType>(
      context, loc_id,
      FacetTypeFromInterface(context, generic_interface->interface_id,
                             specific_id));
  auto result = LookupImplWitness(context, loc_id,
                                  context.types().GetConstantId(lhs_type_id),
                                  facet_type_const_id, /*diagnose=*/false);
  context.inst_block_stack().PopAndDiscard();
  if (result.has_error_value()) {
    return AssignWithLookupResult::Error;
  }
  return result.has_value() ? AssignWithLookupResult::Found
                            : AssignWithLookupResult::NotFound;
}

auto TryBuildAssignOperator(Context& context, SemIR::LocId loc_id,
                            SemIR::InstId lhs_id, SemIR::InstId rhs_id)
    -> SemIR::InstId {
  if (lhs_id == SemIR::ErrorInst::InstId ||
      rhs_id == SemIR::ErrorInst::InstId) {
    return SemIR::InstId::None;
  }

  auto lhs_type_id = context.insts().Get(lhs_id).type_id();
  auto rhs_type_id = context.insts().Get(rhs_id).type_id();
  if (lhs_type_id == SemIR::ErrorInst::TypeId ||
      rhs_type_id == SemIR::ErrorInst::TypeId) {
    return SemIR::InstId::None;
  }

  SemIR::InstId args[] = {context.types().GetTypeInstId(rhs_type_id)};
  Operator op{.interface_name = CoreIdentifier::AssignWith,
              .interface_args_ref = args};

  if (HasCppClassType(context, lhs_id)) {
    auto cpp_op_fn_id =
        LookupCppOperator(context, loc_id, op, {lhs_id, rhs_id});
    if (cpp_op_fn_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    if (cpp_op_fn_id.has_value()) {
      return PerformCall(context, loc_id, cpp_op_fn_id, {lhs_id, rhs_id},
                         /*is_desugared=*/true);
    }
  }

  if (!MayHaveAssignWithImpl(context)) {
    return SemIR::InstId::None;
  }

  switch (ProbeAssignWithImpl(context, loc_id, lhs_type_id, rhs_type_id)) {
    case AssignWithLookupResult::Found:
      return BuildBinaryOperator(context, loc_id, op, lhs_id, rhs_id);
    case AssignWithLookupResult::Error:
      return SemIR::ErrorInst::InstId;
    case AssignWithLookupResult::NotFound:
      return SemIR::InstId::None;
  }
}

}  // namespace Carbon::Check
