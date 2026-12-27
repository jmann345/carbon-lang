// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/action.h"

#include "llvm/ADT/STLExtras.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/generic_region_stack.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/subst.h"
#include "toolchain/check/type.h"
#include "toolchain/sem_ir/constant.h"
#include "toolchain/sem_ir/copy_on_write_block.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/id_kind.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId /*specific_id*/,
                                        SemIR::ConstantId const_id)
    -> SemIR::ConstantDependence {
  // A type operand makes the instruction dependent if it is a
  // template-dependent constant.
  if (!const_id.is_symbolic()) {
    return SemIR::ConstantDependence::None;
  }
  return sem_ir.constant_values().GetSymbolicConstant(const_id).dependence;
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::TypeId type_id)
    -> SemIR::ConstantDependence {
  // A type operand makes the instruction dependent if it is a
  // template-dependent type.
  return OperandDependenceInSpecific(sem_ir, specific_id,
                                     sem_ir.types().GetConstantId(type_id));
}

auto OperandDependence(const SemIR::File& sem_ir, SemIR::TypeId type_id)
    -> SemIR::ConstantDependence {
  return OperandDependenceInSpecific(sem_ir, SemIR::SpecificId::None, type_id);
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::InstId inst_id)
    -> SemIR::ConstantDependence {
  // An instruction operand makes the instruction dependent if its type or
  // constant value is dependent.
  return std::max(
      OperandDependenceInSpecific(sem_ir, specific_id,
                                  sem_ir.insts().Get(inst_id).type_id()),
      OperandDependenceInSpecific(sem_ir, specific_id,
                                  sem_ir.constant_values().Get(inst_id)));
}

auto OperandDependence(const SemIR::File& sem_ir, SemIR::InstId inst_id)
    -> SemIR::ConstantDependence {
  return OperandDependenceInSpecific(sem_ir, SemIR::SpecificId::None, inst_id);
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::MetaInstId inst_id)
    -> SemIR::ConstantDependence {
  if (!inst_id.has_value()) {
    return SemIR::ConstantDependence::None;
  }

  // A meta-instruction operand makes the instruction dependent if its type or
  // constant value is dependent in this specific.
  return std::max(
      OperandDependenceInSpecific(
          sem_ir, specific_id,
          GetTypeOfInstInSpecific(sem_ir, specific_id, inst_id)),
      OperandDependenceInSpecific(
          sem_ir, specific_id,
          SemIR::GetConstantValueInSpecific(sem_ir, specific_id, inst_id)));
}

auto OperandDependence(const SemIR::File& sem_ir, SemIR::MetaInstId inst_id)
    -> SemIR::ConstantDependence {
  return OperandDependenceInSpecific(sem_ir, SemIR::SpecificId::None, inst_id);
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::TypeInstId inst_id)
    -> SemIR::ConstantDependence {
  // An instruction operand makes the instruction dependent if its type or
  // constant value is dependent. TypeInstId has type `TypeType` which is
  // concrete, so we only need to look at the constant value.
  return OperandDependenceInSpecific(sem_ir, specific_id,
                                     sem_ir.constant_values().Get(inst_id));
}

auto OperandDependence(const SemIR::File& sem_ir, SemIR::TypeInstId inst_id)
    -> SemIR::ConstantDependence {
  return OperandDependenceInSpecific(sem_ir, SemIR::SpecificId::None, inst_id);
}

template <typename IdT>
  requires SemIR::Internal::IsIdKindType<IdT> &&
           SameAsOneOf<IdT, SemIR::IdAndKind::NoneType, SemIR::AbsoluteInstId,
                       SemIR::BoolValue, SemIR::CallParamIndex,
                       SemIR::ClangDeclId, SemIR::ConversionTargetKind,
                       SemIR::ElementIndex, SemIR::NameId>
static auto OperandDependenceInSpecific(const SemIR::File& /*sem_ir*/,
                                        SemIR::SpecificId /*specific_id*/,
                                        IdT /*id*/)
    -> SemIR::ConstantDependence {
  return SemIR::ConstantDependence::None;
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::InstBlockId inst_block_id)
    -> SemIR::ConstantDependence {
  auto result = SemIR::ConstantDependence::None;
  for (auto arg_id : sem_ir.inst_blocks().Get(inst_block_id)) {
    result = std::max(result,
                      OperandDependenceInSpecific(sem_ir, specific_id, arg_id));
  }
  return result;
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::MetaInstBlockId inst_block_id)
    -> SemIR::ConstantDependence {
  auto result = SemIR::ConstantDependence::None;
  for (auto arg_id : sem_ir.inst_blocks().Get(inst_block_id)) {
    result =
        std::max(result, OperandDependenceInSpecific(
                             sem_ir, specific_id, SemIR::MetaInstId(arg_id)));
  }
  return result;
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::SpecificId inner_specific_id)
    -> SemIR::ConstantDependence {
  auto specific = sem_ir.specifics().Get(inner_specific_id);
  return OperandDependenceInSpecific(sem_ir, specific_id, specific.args_id);
}

template <typename IdT>
  requires SemIR::Internal::IsIdKindType<IdT>
static auto OperandDependenceInSpecific(const SemIR::File& /*sem_ir*/,
                                        SemIR::SpecificId /*specific_id*/,
                                        IdT /*id*/)
    -> SemIR::ConstantDependence {
  // TODO: Properly handle different argument kinds.
  CARBON_FATAL("Unexpected argument kind for action: {}", IdT::Label);
}

template <typename BundleT>
static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::BundleId<BundleT> bundle_id)
    -> SemIR::ConstantDependence {
  return std::apply(
      [&](auto... ids) {
        return std::max(
            {OperandDependenceInSpecific(sem_ir, specific_id, ids)...});
      },
      sem_ir.bundles().GetAsTuple(bundle_id));
}

static auto OperandDependenceInSpecific(const SemIR::File& sem_ir,
                                        SemIR::SpecificId specific_id,
                                        SemIR::IdAndKind arg)
    -> SemIR::ConstantDependence {
  return arg.Dispatch<SemIR::ConstantDependence>([&](auto id) {
    return OperandDependenceInSpecific(sem_ir, specific_id, id);
  });
}

auto ActionIsPerformable(Context& context, SemIR::Inst action_inst,
                         SemIR::SpecificId specific_id) -> bool {
  // An action that destroys the temporaries of other actions is performable
  // once those actions have been performed and the type of the value it guards,
  // if any, is known. The actions are named, not used as values.
  if (auto destroy = action_inst.TryAs<SemIR::DestroyTemporariesAction>()) {
    auto performed = [&](SemIR::InstId inst_id) {
      return OperandDependenceInSpecific(context.sem_ir(), specific_id,
                                         SemIR::MetaInstId(inst_id)) <
             SemIR::ConstantDependence::Template;
    };
    return llvm::all_of(context.inst_blocks().Get(destroy->actions_id),
                        performed) &&
           (!destroy->value_type_inst_id.has_value() ||
            OperandDependenceInSpecific(context.sem_ir(), specific_id,
                                        destroy->value_type_inst_id) <
                SemIR::ConstantDependence::Template);
  }

  // A form-parameterized action is performable if we can see at least the top
  // level of its form's structure (i.e. it is not an action or a splice).
  // TODO: Can we represent this as a different operand type instead?
  if (auto form_parameterized_action =
          action_inst.TryAs<SemIR::AnyFormParamAction>()) {
    auto form_const_id =
        context.constant_values().Get(form_parameterized_action->form_id);
    auto form_id = context.constant_values().GetInstIdIfValid(form_const_id);
    if (!form_id.has_value()) {
      // This is an error which will be diagnosed elsewhere, so we should just
      // get out of its way.
      return true;
    }
    auto form_inst = context.insts().Get(form_id);
    switch (form_inst.kind()) {
      case SemIR::InitForm::Kind:
      case SemIR::RefForm::Kind:
      case SemIR::ValueForm::Kind:
      case SemIR::ErrorInst::Kind:
        return true;
      default:
        return false;
    }
  }

  // A call to an imported C++ function or a C++ template name is resolved by
  // Clang, which needs the arguments, or their types, to be concrete: it waits
  // for them even when they are only symbolic, as a checked generic's `T` and
  // `x: T` are (`PerformCall`, `PerformCallToNonFunction`).
  if (auto call = action_inst.TryAs<SemIR::CallAction>()) {
    auto inst_ids = context.inst_blocks().Get(call->inst_block_id);
    if (context.types().Is<SemIR::CppTemplateNameType>(
            context.insts().Get(inst_ids.front()).type_id()) ||
        std::holds_alternative<SemIR::CalleeCppOverloadSet>(
            SemIR::GetCallee(context.sem_ir(), inst_ids.front()))) {
      for (auto arg_id : inst_ids.drop_front()) {
        if (OperandDependenceInSpecific(context.sem_ir(), specific_id,
                                        SemIR::MetaInstId(arg_id)) >
            SemIR::ConstantDependence::None) {
          return false;
        }
      }
    }
  }

  return OperandDependenceInSpecific(context.sem_ir(), specific_id,
                                     action_inst.type_id()) <
             SemIR::ConstantDependence::Template &&
         OperandDependenceInSpecific(context.sem_ir(), specific_id,
                                     action_inst.arg0_and_kind()) <
             SemIR::ConstantDependence::Template &&
         OperandDependenceInSpecific(context.sem_ir(), specific_id,
                                     action_inst.arg1_and_kind()) <
             SemIR::ConstantDependence::Template;
}

auto AddSpliceInst(Context& context, SemIR::InstId inst_value_id,
                   SemIR::TypeInstId result_type_inst_id) -> SemIR::InstId {
  if (!result_type_inst_id.has_value()) {
    result_type_inst_id = AddTypeInst<SemIR::TypeOfInst>(
        context, SemIR::LocId(inst_value_id),
        {.type_id = SemIR::TypeType::TypeId, .inst_id = inst_value_id});
  }
  return AddInst<SemIR::SpliceInst>(
      context, SemIR::LocId(inst_value_id),
      {.type_id = context.types().GetTypeIdForTypeInstId(result_type_inst_id),
       .inst_id = inst_value_id});
}

// Refine one operand of an action. Given an argument from a template, this
// produces an argument that has the template-dependent parts replaced with
// their concrete values, so that the action doesn't need to know which specific
// it is operating on.
//
// This is the default case, for ID kinds that can't be refined.
template <typename IdT>
  requires SemIR::Internal::IsIdKindType<IdT>
static auto RefineTypedOperand(Context& /*context*/, SemIR::LocId /*loc_id*/,
                               IdT id) -> IdT {
  return id;
}

static auto RefineTypedOperand(Context& context, SemIR::LocId /*loc_id*/,
                               SemIR::MetaInstId inst_id) -> SemIR::MetaInstId {
  if (!inst_id.has_value()) {
    return SemIR::InstId::None;
  }

  // An initializer in the template's body is shared by every specific, so give
  // each specific storage of its own for it.
  SpliceTemporaryStorageArgs(context, inst_id);

  // TODO: Can we delete this check?
  if (context.insts().Is<SemIR::SpliceInst>(inst_id)) {
    // The argument will evaluate to the spliced instruction, which is already
    // refined.
    return inst_id;
  }

  // If the constant value of the instruction is template-dependent and
  // unattached, replace it with a corresponding attached constant value.
  auto const_id = context.constant_values().GetAttached(inst_id);
  if (const_id.is_symbolic() &&
      !context.constant_values().IsAttached(const_id)) {
    return GetOrAddInstWithSpecificConstantValue(context, inst_id);
  }

  // If the type or constant value of the operand is template-dependent, it will
  // be refined when the action is performed, once we know which specific we're
  // performing it in.
  return inst_id;
}

template <typename DerivedInstIdT>
  requires SemIR::Internal::IsIdKindType<DerivedInstIdT> &&
           std::derived_from<DerivedInstIdT, SemIR::InstId>
static auto RefineTypedOperand(Context& context, SemIR::LocId /*loc_id*/,
                               DerivedInstIdT inst_id) -> DerivedInstIdT {
  // Refine an instruction that refers to a value within the current generic to
  // refer to the corresponding value within the specific. This is analogous to
  // the work we do to rebuild generic constants in the eval block, but is done
  // as refinement rather than rebuilding since action instructions *only* live
  // in the eval block.
  auto result = GetOrAddInstWithSpecificConstantValue(context, inst_id);
  if constexpr (requires { DerivedInstIdT(result); }) {
    return DerivedInstIdT(result);
  } else {
    return DerivedInstIdT::UnsafeMake(result);
  }
}

template <typename DerivedInstBlockIdT>
  requires SemIR::Internal::IsIdKindType<DerivedInstBlockIdT> &&
           std::derived_from<DerivedInstBlockIdT, SemIR::InstBlockId>
static auto RefineTypedOperand(Context& context, SemIR::LocId loc_id,
                               DerivedInstBlockIdT inst_block_id)
    -> DerivedInstBlockIdT {
  auto block = context.inst_blocks().Get(inst_block_id);

  llvm::SmallVector<SemIR::InstId> new_block;
  new_block.reserve(block.size());
  bool any_changed = false;
  for (auto inst_id : block) {
    new_block.push_back(RefineTypedOperand(
        context, loc_id, typename DerivedInstBlockIdT::InstIdT(inst_id)));
    any_changed |= new_block.back() != inst_id;
  }
  if (!any_changed) {
    return inst_block_id;
  }
  return DerivedInstBlockIdT(context.inst_blocks().AddCanonical(new_block));
}

template <typename BundleT>
static auto RefineTypedOperand(Context& context, SemIR::LocId loc_id,
                               SemIR::BundleId<BundleT> bundle_id)
    -> SemIR::BundleId<BundleT> {
  auto bundle_tuple = context.bundles().GetAsTuple(bundle_id);
  BundleT refined_bundle = std::apply(
      [&](auto... bundle_fields) {
        // This can't actually recurse, because bundles can't contain bundle
        // IDs.
        return BundleT{RefineTypedOperand(context, loc_id, bundle_fields)...};
      },
      bundle_tuple);
  return context.bundles().AddCanonical(refined_bundle);
}

// Dynamically dispatched wrapper for RefineTypedOperand.
static auto RefineOperand(Context& context, SemIR::LocId loc_id,
                          SemIR::IdAndKind arg) -> int32_t {
  return arg.Dispatch<int32_t>([&](auto id) {
    return SemIR::ToRaw(RefineTypedOperand(context, loc_id, id));
  });
}

// Refine the operands of an action, ensuring that they will refer to concrete
// instructions that don't have template-dependent types.
static auto RefineOperands(Context& context, SemIR::LocId loc_id,
                           SemIR::Inst action) -> SemIR::Inst {
  // The actions that a `DestroyTemporariesAction` names are keys, not values,
  // so they are left as they are; see `DestroyTemporariesAction::actions_id`.
  if (auto destroy = action.TryAs<SemIR::DestroyTemporariesAction>()) {
    if (destroy->value_type_inst_id.has_value()) {
      destroy->value_type_inst_id =
          RefineTypedOperand(context, loc_id, destroy->value_type_inst_id);
    }
    return *destroy;
  }
  auto arg0 = RefineOperand(context, loc_id, action.arg0_and_kind());
  auto arg1 = RefineOperand(context, loc_id, action.arg1_and_kind());
  action.SetArgs(arg0, arg1);
  return action;
}

namespace {
// Finds the pack index in a constant, without substituting into it.
class FindPackIndexCallbacks final : public SubstInstCallbacks {
 public:
  explicit FindPackIndexCallbacks(Context* context)
      : SubstInstCallbacks(context) {}

  auto Subst(SemIR::InstId& inst_id) -> SubstResult override {
    if (found_ || !context().constant_values().Get(inst_id).is_symbolic()) {
      return FullySubstituted;
    }
    if (context().insts().Is<SemIR::PackIndex>(inst_id)) {
      found_ = true;
      return FullySubstituted;
    }
    return SubstOperands;
  }

  auto Rebuild(SemIR::InstId orig_inst_id, SemIR::Inst /*new_inst*/)
      -> SemIR::InstId override {
    return orig_inst_id;
  }

  auto found() const -> bool { return found_; }

 private:
  bool found_ = false;
};
}  // namespace

// Returns whether the value of `inst_id`, or its type, depends on the pack
// index of an enclosing pack expansion, as an element of a pack of different
// types does: `each T`, or `each x` of type `each T`, is a different type or
// value in each iteration (docs/design/variadics.md, "Iterative typechecking of
// pack expansions").
static auto DependsOnPackIndex(Context& context, SemIR::InstId inst_id)
    -> bool {
  if (!inst_id.has_value()) {
    return false;
  }
  auto uses_pack_index = [&](SemIR::ConstantId const_id) {
    if (!const_id.is_symbolic()) {
      return false;
    }
    FindPackIndexCallbacks callbacks(&context);
    SubstInst(context, context.constant_values().GetInstId(const_id),
              callbacks);
    return callbacks.found();
  };
  auto type_id = context.insts().Get(inst_id).type_id();
  return uses_pack_index(context.constant_values().Get(inst_id)) ||
         (type_id.has_value() &&
          uses_pack_index(context.types().GetConstantId(type_id)));
}

// Returns whether `pred` holds for an instruction operand of `action` or for an
// instruction in an operand block.
static auto AnyOperand(Context& context, SemIR::Inst action,
                       llvm::function_ref<auto(SemIR::InstId)->bool> pred)
    -> bool {
  auto any = [&](SemIR::IdAndKind arg) {
    return arg.Dispatch<bool>([&](auto id) {
      using IdT = decltype(id);
      if constexpr (std::derived_from<IdT, SemIR::InstId>) {
        return pred(id);
      } else if constexpr (std::derived_from<IdT, SemIR::InstBlockId>) {
        return id.has_value() &&
               llvm::any_of(context.inst_blocks().Get(id), pred);
      } else {
        return false;
      }
    });
  };
  return any(action.arg0_and_kind()) || any(action.arg1_and_kind());
}

// Returns whether an operand of `action` depends on the pack index of an
// enclosing pack expansion. A dependent action is performed once for each
// specific, but such an operand differs between the expansion's iterations.
static auto ActionDependsOnPackIndex(Context& context, SemIR::Inst action)
    -> bool {
  if (context.pack_expansion_stack().empty()) {
    return false;
  }
  return AnyOperand(context, action, [&](SemIR::InstId inst_id) {
    return DependsOnPackIndex(context, inst_id);
  });
}

// Returns whether `inst_id` is a run-time tuple or struct literal with a pack
// segment, such as `(... each x)`, directly or in a nested literal. The segment
// is one element of the literal, of pack type, but stands for the pack's
// elements in the tuple's type, so a specific that performs an action on the
// literal as formed would find one element where its tuple type has the
// segment's (docs/design/variadics.md, "Iterative typechecking of pack
// expansions").
static auto IsLiteralWithPackSegment(Context& context, SemIR::InstId inst_id)
    -> bool {
  llvm::SmallVector<SemIR::InstId> worklist = {inst_id};
  while (!worklist.empty()) {
    auto literal_id = worklist.pop_back_val();
    if (!literal_id.has_value() ||
        context.constant_values().Get(literal_id).is_constant()) {
      continue;
    }
    auto literal = context.insts().Get(literal_id);
    auto elements_id = SemIR::InstBlockId::None;
    if (auto tuple_literal = literal.TryAs<SemIR::TupleLiteral>()) {
      elements_id = tuple_literal->elements_id;
    } else if (auto struct_literal = literal.TryAs<SemIR::StructLiteral>()) {
      elements_id = struct_literal->elements_id;
    } else {
      continue;
    }
    for (auto element_id : context.inst_blocks().Get(elements_id)) {
      if (context.types().Is<SemIR::PackType>(
              context.insts().Get(element_id).type_id())) {
        return true;
      }
      worklist.push_back(element_id);
    }
  }
  return false;
}

auto AddDependentActionInst(Context& context, SemIR::LocIdAndInst action)
    -> SemIR::InstId {
  // An action on an element of a pack of different types would need to be
  // performed once per iteration of the expansion.
  if (ActionDependsOnPackIndex(context, action.inst)) {
    context.TODO(action.loc_id,
                 "C++ or template-dependent action on an element of a pack "
                 "of different types");
    return SemIR::ErrorInst::InstId;
  }
  // So would an action on a literal with a pack segment, once per element of
  // the segment.
  if (AnyOperand(context, action.inst, [&](SemIR::InstId inst_id) {
        return IsLiteralWithPackSegment(context, inst_id);
      })) {
    context.TODO(action.loc_id,
                 "C++ or template-dependent action on a tuple literal with a "
                 "pack segment");
    return SemIR::ErrorInst::InstId;
  }
  action.inst = RefineOperands(context, action.loc_id, action.inst);
  return AddTemplateConstantInstToEvalBlock(context, action);
}

auto AddActionCleanupIfInFunctionBody(Context& context, SemIR::InstId action_id,
                                      SemIR::TypeInstId result_type_inst_id)
    -> void {
  // A type has no temporaries to destroy.
  if (result_type_inst_id.has_value() &&
      context.types().GetTypeIdForTypeInstId(result_type_inst_id) ==
          SemIR::TypeType::TypeId) {
    return;
  }
  // Not done for an action in a pack expansion, which is performed once per
  // element; nor unless the innermost pending generic region is the definition
  // of a generic. Scratch regions whose blocks are discarded push a region
  // with no generic or a declaration region (`deduce.cpp`,
  // `handle_question.cpp`, `custom_witness.cpp`, `cpp/thunk.cpp`), so an
  // action that they splice is not registered and no destroy can name an
  // instruction that is never in the function body.
  if (context.insts().Is<SemIR::DestroyTemporariesAction>(action_id) ||
      context.delayed_action_depth() != 0 ||
      !context.scope_stack().IsInFunctionScope() ||
      !context.scope_stack().IsCleanupScope() ||
      !context.pack_expansion_stack().empty() ||
      context.generic_region_stack().Empty()) {
    return;
  }
  auto pending = context.generic_region_stack().PeekPendingGeneric();
  if (pending.generic_id.has_value() &&
      pending.region == SemIR::GenericInstIndex::Region::Definition) {
    context.scope_stack().PushCleanupFor(action_id);
  }
}

auto AddDependentActionSplice(Context& context, SemIR::LocIdAndInst action,
                              SemIR::TypeInstId result_type_inst_id)
    -> SemIR::InstId {
  action.inst = RefineOperands(context, action.loc_id, action.inst);

  auto inst_id = AddDependentActionInst(context, action);
  // The action was refused.
  if (inst_id == SemIR::ErrorInst::InstId) {
    return inst_id;
  }
  AddActionCleanupIfInFunctionBody(context, inst_id, result_type_inst_id);
  return AddSpliceInst(context, inst_id, result_type_inst_id);
}

// Refine one operand of an action that is being performed within a specific.
// Given an operand of an action from a generic, this produces an operand that
// refers to the corresponding instruction within the specific, so that the
// action doesn't need to know which specific it is operating on.
//
// This is the default case, for ID kinds that never need to be refined.
template <typename IdT>
  requires SemIR::Internal::IsIdKindType<IdT>
static auto RefineTypedOperandInSpecific(Context& /*context*/,
                                         SemIR::SpecificId /*specific_id*/,
                                         IdT id) -> IdT {
  return id;
}

// Returns whether `inst_id`, which is an instruction within a generic, needs a
// `SpecificInst` in order to be referred to from within a specific. If the
// instruction isn't symbolic within the generic, then either it doesn't depend
// on the specific at all, or evaluation has already replaced it with the
// corresponding instruction from the specific. An aggregate literal is
// converted element by element (`GetAggregateLiteralElements`), so a runtime
// literal such as `{.a = x, .b = N}` needs one too when an element does, so
// that its elements are referred to in the specific: `N` is the specific's
// constant there rather than a template-dependent value.
static auto NeedsSpecificInst(Context& context, SemIR::InstId inst_id) -> bool {
  // The instruction and the elements of the literals it holds, still to test.
  llvm::SmallVector<SemIR::InstId> work = {inst_id};
  while (!work.empty()) {
    auto id = work.pop_back_val();
    auto inst = context.insts().Get(id);
    if (inst.type_id().is_symbolic() ||
        context.constant_values().Get(id).is_symbolic()) {
      return true;
    }
    if (auto literal = inst.TryAs<SemIR::StructLiteral>()) {
      llvm::append_range(work, context.inst_blocks().Get(literal->elements_id));
    } else if (auto literal = inst.TryAs<SemIR::TupleLiteral>()) {
      llvm::append_range(work, context.inst_blocks().Get(literal->elements_id));
    }
  }
  return false;
}

auto AddSpecificInst(Context& context, SemIR::InstId inst_id,
                     SemIR::SpecificId specific_id) -> SemIR::InstId {
  auto add_specific_inst = [&](SemIR::InstId id) -> SemIR::InstId {
    if (!NeedsSpecificInst(context, id)) {
      return id;
    }
    return AddInst<SemIR::SpecificInst>(
        context, SemIR::LocId(id),
        {.type_id = GetTypeOfInstInSpecific(context.sem_ir(), specific_id, id),
         .inst_id = id,
         .specific_id = specific_id});
  };

  // A symbolic musteval call has been checked, but its selected return
  // expression isn't known until we have the specific. Evaluate it with
  // the actual arguments, so a reference in the result can still name them.
  if (auto call = context.insts().TryGetAs<SemIR::Call>(inst_id);
      call && context.constant_values().Get(inst_id).is_symbolic()) {
    auto value_id = SemIR::GetConstantValueInSpecific(context.sem_ir(),
                                                      specific_id, inst_id);
    if (value_id.is_concrete() &&
        SemIR::RefersToTemporary(
            context.sem_ir(), context.constant_values().GetInstId(value_id))) {
      auto callee =
          SemIR::GetCallee(context.sem_ir(), call->callee_id, specific_id);
      auto* fn = std::get_if<SemIR::CalleeFunction>(&callee);
      if (fn && context.functions().Get(fn->function_id).evaluation_mode ==
                    SemIR::Function::EvaluationMode::MustEval) {
        // Return storage belongs to the delayed conversion. It follows the
        // splice to the temporary for this specific, so don't hide that
        // splice inside a SpecificInst.
        auto ranges =
            context.functions().Get(fn->function_id).call_param_ranges;
        llvm::SmallVector<SemIR::InstId> args;
        for (auto arg_id : context.inst_blocks().Get(call->args_id)) {
          auto index = static_cast<int>(args.size());
          if (arg_id.has_value() && (index < ranges.return_begin().index ||
                                     index >= ranges.return_end().index)) {
            arg_id = add_specific_inst(arg_id);
          }
          args.push_back(arg_id);
        }
        // A bound method already has its receiver in the argument list.
        auto callee_id = call->callee_id;
        if (auto bound = SemIR::TryGetCalleeAsBoundMethod(
                context.sem_ir(), callee_id, SemIR::SpecificId::None)) {
          callee_id = bound->function_decl_id;
        }
        // If projection fails, keep the concrete musteval call. Lowering
        // recognizes it as a constant and copies it into the return storage.
        return AddInst<SemIR::Call>(
            context, SemIR::LocId(inst_id),
            {.type_id = GetTypeOfInstInSpecific(context.sem_ir(), specific_id,
                                                inst_id),
             .callee_id = add_specific_inst(callee_id),
             .args_id = context.inst_blocks().Add(args)});
      }
    }
  }

  // A call takes the object and the function from the `BoundMethod` itself
  // (`GetCallee`), so refer to each of them in the specific and bind them
  // again.
  if (auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
          context.sem_ir(), inst_id, SemIR::SpecificId::None)) {
    auto object_id = add_specific_inst(bound_method->object_id);
    auto function_decl_id = add_specific_inst(bound_method->function_decl_id);
    if (object_id == bound_method->object_id &&
        function_decl_id == bound_method->function_decl_id) {
      return inst_id;
    }
    return AddInst<SemIR::BoundMethod>(context, SemIR::LocId(inst_id),
                                       {.type_id = bound_method->type_id,
                                        .object_id = object_id,
                                        .function_decl_id = function_decl_id});
  }

  return add_specific_inst(inst_id);
}

auto AddSpecificInstToPendingBlock(PendingBlock& block, SemIR::InstId inst_id,
                                   SemIR::SpecificId specific_id)
    -> SemIR::InstId {
  if (!NeedsSpecificInst(block.context(), inst_id)) {
    return inst_id;
  }

  return block.AddInst<SemIR::SpecificInst>(
      SemIR::LocId(inst_id),
      {.type_id = GetTypeOfInstInSpecific(block.context().sem_ir(), specific_id,
                                          inst_id),
       .inst_id = inst_id,
       .specific_id = specific_id});
}

static auto RefineTypedOperandInSpecific(Context& context,
                                         SemIR::SpecificId specific_id,
                                         SemIR::MetaInstId inst_id)
    -> SemIR::MetaInstId {
  return AddSpecificInst(context, inst_id, specific_id);
}

static auto RefineTypedOperandInSpecific(Context& context,
                                         SemIR::SpecificId specific_id,
                                         SemIR::MetaInstBlockId inst_block_id)
    -> SemIR::MetaInstBlockId {
  auto block = context.inst_blocks().Get(inst_block_id);

  llvm::SmallVector<SemIR::InstId> new_block;
  new_block.reserve(block.size());
  bool any_changed = false;
  for (auto inst_id : block) {
    new_block.push_back(RefineTypedOperandInSpecific(
        context, specific_id, SemIR::MetaInstId(inst_id)));
    any_changed |= new_block.back() != inst_id;
  }
  if (!any_changed) {
    return inst_block_id;
  }
  return SemIR::MetaInstBlockId(context.inst_blocks().AddCanonical(new_block));
}

template <typename BundleT>
static auto RefineTypedOperandInSpecific(Context& context,
                                         SemIR::SpecificId specific_id,
                                         SemIR::BundleId<BundleT> bundle_id)
    -> SemIR::BundleId<BundleT> {
  auto bundle_tuple = context.bundles().GetAsTuple(bundle_id);
  BundleT refined_bundle = std::apply(
      [&](auto... bundle_fields) {
        // This can't actually recurse, because bundles can't contain bundle
        // IDs.
        return BundleT{RefineTypedOperandInSpecific(context, specific_id,
                                                    bundle_fields)...};
      },
      bundle_tuple);
  return context.bundles().AddCanonical(refined_bundle);
}

// Dynamically dispatched wrapper for RefineTypedOperandInSpecific.
static auto RefineOperandInSpecific(Context& context,
                                    SemIR::SpecificId specific_id,
                                    SemIR::IdAndKind arg) -> int32_t {
  return arg.Dispatch<int32_t>([&](auto id) {
    return SemIR::ToRaw(RefineTypedOperandInSpecific(context, specific_id, id));
  });
}

auto Internal::RefineOperandsInSpecific(Context& context,
                                        SemIR::SpecificId specific_id,
                                        SemIR::Inst action) -> SemIR::Inst {
  auto arg0 =
      RefineOperandInSpecific(context, specific_id, action.arg0_and_kind());
  auto arg1 =
      RefineOperandInSpecific(context, specific_id, action.arg1_and_kind());
  action.SetArgs(arg0, arg1);
  return action;
}

auto Internal::BeginPerformDelayedAction(Context& context) -> void {
  // Push an `InstBlock` to hold any instructions created by the action.
  // Note that we assume that actions don't need to create multiple blocks. If
  // this changes, we should push a region too.
  context.inst_block_stack().Push();
  context.pattern_block_stack().Push();

  // The action is being performed within a specific, so the instructions it
  // creates belong to that specific, not to whatever generic we might be in the
  // middle of checking. Track them in a separate generic region, which
  // `EndPerformDelayedAction` discards, leaving them unattached.
  StartGenericDecl(context);
  // See `Context::delayed_action_depth`.
  ++context.delayed_action_depth();

  // Collect the cleanups of the temporaries the action makes, so that a
  // `DestroyTemporariesAction` can destroy them. No scope is open while a
  // file's imports are processed; see `SpecificEvalCleanupScope` in `eval.cpp`.
  if (!context.scope_stack().IsEmpty()) {
    context.scope_stack().PushForSameRegion(
        ScopeStack::CleanupScopeKind::Owned);
  }
}

auto Internal::EndPerformDelayedAction(Context& context,
                                       SemIR::InstId action_id,
                                       SemIR::InstId result_id)
    -> SemIR::InstId {
  --context.delayed_action_depth();
  // If the only created instruction is the result, then we can use it directly.
  auto contents = context.inst_block_stack().PeekCurrentBlockContents();
  auto pattern_contents =
      context.pattern_block_stack().PeekCurrentBlockContents();
  if ((contents == llvm::ArrayRef(result_id) && pattern_contents.empty()) ||
      (pattern_contents == llvm::ArrayRef(result_id) && contents.empty())) {
    context.inst_block_stack().PopAndDiscard();
    context.pattern_block_stack().PopAndDiscard();
  } else {
    // Otherwise, create a splice_block to represent the sequence of
    // instructions created by the action.
    auto block_id = SemIR::InstBlockId::None;
    if (pattern_contents.empty()) {
      block_id = context.inst_block_stack().Pop();
      context.pattern_block_stack().PopAndDiscard();
    } else {
      // TODO: pattern insts can depend on non-pattern insts, so we'll probably
      // eventually need to support actions that produce both.
      CARBON_CHECK(contents.empty());
      block_id = context.pattern_block_stack().Pop();
      context.inst_block_stack().PopAndDiscard();
    }
    auto result = context.insts().GetWithLocId(result_id);
    result_id =
        AddInstInNoBlock(context, result.loc_id,
                         SemIR::SpliceBlock{.type_id = result.inst.type_id(),
                                            .block_id = block_id,
                                            .result_id = result_id});
  }

  // Record the cleanups of the temporaries the action made, under the action,
  // and leave them to a `DestroyTemporariesAction`. A record replaces the one
  // from the previous element of a pack expansion.
  if (!context.scope_stack().IsEmpty()) {
    auto depth = context.scope_stack().ambient_cleanup_scope_depth();
    if (auto* records = context.delayed_action_cleanups();
        records && action_id.has_value()) {
      auto cleanups = context.scope_stack().GetCleanupsSince(depth);
      records->Update(action_id, cleanups.empty()
                                     ? SemIR::InstBlockId::Empty
                                     : context.inst_blocks().Add(cleanups));
    }
    context.scope_stack().DiscardCleanupsSince(depth);
    context.scope_stack().Pop();
  }

  // Discard the generic region pushed by `BeginPerformDelayedAction`. This is
  // done last so that the `splice_block` above is also left unattached.
  DiscardGenericDecl(context);
  return result_id;
}

}  // namespace Carbon::Check
