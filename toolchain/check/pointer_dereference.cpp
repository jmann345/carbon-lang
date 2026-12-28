// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/pointer_dereference.h"

#include "toolchain/check/action.h"
#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/type.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/type.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto IsOpaqueTemplateDependentType(Context& context, SemIR::TypeId type_id)
    -> bool {
  // A qualifier does not tell what kind of type is qualified: `const T` is as
  // opaque as `T`.
  type_id = context.types().GetUnqualifiedType(type_id);
  if (OperandDependence(context.sem_ir(), type_id) !=
      SemIR::ConstantDependence::Template) {
    return false;
  }
  // A template parameter, the type of a dependent operation's result, or a
  // type that a dependent operation produces, such as `T.Elem`.
  return context.types()
      .IsOneOf<SemIR::SymbolicBinding, SemIR::FacetAccessType,
               SemIR::TypeOfInst, SemIR::SpliceInst>(type_id);
}

// Diagnoses a dereference of a value of a non-pointer type.
static auto DiagnoseNotPointer(Context& context, SemIR::LocId loc_id,
                               PointerDereferenceKind kind,
                               SemIR::TypeId not_pointer_type_id) -> void {
  // TODO: Pass in the expression we're trying to dereference to produce a
  // better diagnostic.
  if (kind == PointerDereferenceKind::Arrow) {
    CARBON_DIAGNOSTIC(ArrowOperatorOfNonPointer, Error,
                      "cannot apply `->` operator to non-pointer type {0}",
                      SemIR::TypeId);
    context.emitter().Emit(LocIdForDiagnostics::TokenOnly(loc_id),
                           ArrowOperatorOfNonPointer, not_pointer_type_id);
    return;
  }
  // TODO: Check for any facet here, rather than only a type.
  if (not_pointer_type_id == SemIR::TypeType::TypeId) {
    CARBON_DIAGNOSTIC(DerefOfType, Error,
                      "cannot dereference a type; to form a pointer type, "
                      "write the `*` after the pointee type");
    context.emitter().Emit(LocIdForDiagnostics::TokenOnly(loc_id), DerefOfType);
    return;
  }
  CARBON_DIAGNOSTIC(DerefOfNonPointer, Error,
                    "cannot dereference operand of non-pointer type {0}",
                    SemIR::TypeId);
  context.emitter().Emit(LocIdForDiagnostics::TokenOnly(loc_id),
                         DerefOfNonPointer, not_pointer_type_id);
}

auto PerformPointerDereference(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId base_id,
                               PointerDereferenceKind kind) -> SemIR::InstId {
  // Proposal 2200: a dereference of a template-dependent operand whose type's
  // kind is not known yet is checked when the template is instantiated.
  if (IsOpaqueTemplateDependentType(context,
                                    context.insts().Get(base_id).type_id())) {
    return AddDependentActionSplice<SemIR::PointerDereferenceAction>(
        context, loc_id,
        {.type_id = SemIR::InstType::TypeId,
         .pointer_id = base_id,
         .is_arrow =
             SemIR::BoolValue::From(kind == PointerDereferenceKind::Arrow)},
        SemIR::TypeInstId::None);
  }
  // `p->member` is `(*p).member`. Resolve C++ operator* on the original
  // expression before value acquisition loses its reference category.
  // A type-based CppUnsafeDeref witness can't distinguish these overloads.
  auto [base_type_id, quals] = context.types().GetUnqualifiedTypeAndQualifiers(
      context.insts().Get(base_id).type_id());
  if ((quals == SemIR::TypeQualifiers::None ||
       quals == SemIR::TypeQualifiers::Const) &&
      IsImportedCppRecord(context, base_type_id)) {
    auto fn_id = LookupCppOperator(
        context, loc_id, {.interface_name = CoreIdentifier::CppUnsafeDeref},
        {base_id});
    if (fn_id.has_value()) {
      return PerformCall(context, loc_id, fn_id, {base_id},
                         /*is_desugared=*/true);
    }
    // In particular, a mutable-only operator isn't viable for a value.
    // Don't try the range iterator witness after expression lookup failed.
    DiagnoseNotPointer(context, loc_id, kind,
                       context.insts().Get(base_id).type_id());
    return SemIR::ErrorInst::InstId;
  }

  // TODO: Once we have a finalized design for a pointer interface, use
  //
  //   HandleUnaryOperator(context, loc_id, {"Pointer", "Dereference"});
  //
  // to convert to a pointer value.
  base_id = ConvertToValueExpr(context, base_id);
  auto type_id = context.types().GetUnqualifiedType(
      context.insts().Get(base_id).type_id());
  auto result_type_id = SemIR::ErrorInst::TypeId;
  if (auto pointer_type =
          context.types().TryGetAs<SemIR::PointerType>(type_id)) {
    result_type_id =
        context.types().GetTypeIdForTypeInstId(pointer_type->pointee_id);
  } else if (type_id != SemIR::ErrorInst::TypeId) {
    DiagnoseNotPointer(context, loc_id, kind, type_id);
  }
  return AddInst<SemIR::Deref>(
      context, loc_id, {.type_id = result_type_id, .pointer_id = base_id});
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::PointerDereferenceAction action) -> SemIR::InstId {
  return PerformPointerDereference(context, loc_id, action.pointer_id,
                                   action.is_arrow.ToBool()
                                       ? PointerDereferenceKind::Arrow
                                       : PointerDereferenceKind::Star);
}

}  // namespace Carbon::Check
