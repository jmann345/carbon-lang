// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/lower/function_context.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/file.h"

namespace Carbon::Lower {

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::AcquireValue inst) -> void {
  auto inst_type = context.GetTypeIdOfInst(inst_id);
  if (auto element_types = context.GetValueAggregateElementTypes(inst_type)) {
    // This is an adapter for a tuple or struct type, a type that a generic
    // doesn't know to be one, or one whose object comes from a
    // `Core.MaybeUnformed`. Otherwise, a tuple or struct has an instruction for
    // each element.
    bool is_folded_value =
        context.GetValueServesConstantValueRep(inst.value_id);
    context.AddIntToCurrentFingerprint(is_folded_value);
    auto* operand = context.GetValue(inst.value_id);
    context.SetLocal(inst_id,
                     is_folded_value
                         ? operand
                         : context.AcquireValueAggregate(
                               inst_type, *std::move(element_types), operand));
    return;
  }
  switch (context.GetValueRepr(inst_type).repr.kind) {
    case SemIR::ValueRepr::Unknown:
      CARBON_FATAL(
          "Value acquisition for type with incomplete value representation");
    case SemIR::ValueRepr::Dependent:
      CARBON_FATAL(
          "Value acquisition for type with dependent value representation");
    case SemIR::ValueRepr::None:
      // Nothing should use this value, but StubRef needs a value to
      // propagate.
      // TODO: Remove this now the StubRefs are gone.
      context.SetLocal(inst_id,
                       llvm::PoisonValue::get(context.GetType(inst_type)));
      break;
    case SemIR::ValueRepr::Copy: {
      // A reference operand can constant-fold to a value-category constant --
      // e.g. a `ClassElementAccess` into a constant-bound aggregate `let`,
      // such as the discriminant field of an imported constant choice
      // (`FileContext::GetConstant` then serves the folded constant's value
      // representation, not an address) -- in which case there is nothing to
      // load: the served constant IS the acquired value, the same
      // pass-through shape as the pointer arm below. Fingerprint the branch
      // so specifics differing only in operand fold-ness never coalesce.
      bool is_folded_value =
          context.GetValueServesConstantValueRep(inst.value_id);
      context.AddIntToCurrentFingerprint(is_folded_value);
      auto* operand = context.GetValue(inst.value_id);
      context.SetLocal(inst_id, is_folded_value
                                    ? operand
                                    : context.LoadObject(inst_type, operand));
      break;
    }
    case SemIR::ValueRepr::Pointer:
      context.SetLocal(inst_id, context.GetValue(inst.value_id));
      break;
    case SemIR::ValueRepr::Custom:
      CARBON_FATAL("TODO: Add support for AcquireValue with custom value rep");
  }
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::MarkInPlaceInit inst) -> void {
  context.SetLocal(inst_id, context.GetValue(inst.dest_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::Temporary inst) -> void {
  if (SemIR::GetExprCategory(
          context.sem_ir(), inst.init_id, &context.specific_sem_ir(),
          context.specific_id()) != SemIR::ExprCategory::InPlaceInitializing) {
    context.InitializeStorage(context.GetTypeIdOfInst(inst_id), inst.storage_id,
                              inst.init_id);
  }
  context.SetLocal(inst_id, context.GetValue(inst.storage_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::TemporaryStorage /*inst*/) -> void {
  context.SetLocal(
      inst_id, context.CreateStorage(context.GetTypeIdOfInst(inst_id), "temp"));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ValueAsRef inst) -> void {
  CARBON_CHECK(SemIR::GetExprCategory(
                   context.sem_ir(), inst.value_id, &context.specific_sem_ir(),
                   context.specific_id()) == SemIR::ExprCategory::Value);
  auto inst_type = context.GetTypeIdOfInst(inst_id);
  auto value_repr = context.GetValueRepr(inst_type);
  CARBON_CHECK(value_repr.repr.kind == SemIR::ValueRepr::Pointer);
  context.SetLocal(inst_id, context.GetValue(inst.value_id));
}

auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
                SemIR::ValueOfInitializer inst) -> void {
  CARBON_CHECK(SemIR::GetExprCategory(context.sem_ir(), inst.init_id,
                                      &context.specific_sem_ir(),
                                      context.specific_id()) ==
               SemIR::ExprCategory::ReprInitializing);
  auto inst_type = context.GetTypeIdOfInst(inst_id);
  auto value_repr = context.GetValueRepr(inst_type);
  auto init_repr = context.GetInitRepr(inst_type);
  CARBON_CHECK(value_repr.repr.kind == SemIR::ValueRepr::Copy);
  CARBON_CHECK(init_repr.kind == SemIR::InitRepr::ByCopy);
  context.SetLocal(inst_id, context.GetValue(inst.init_id));
}

}  // namespace Carbon::Lower
