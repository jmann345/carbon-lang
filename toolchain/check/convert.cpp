// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/convert.h"

#include <algorithm>
#include <optional>
#include <string>
#include <utility>

#include "common/check.h"
#include "common/map.h"
#include "common/set.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/base_path.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/sum_type.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/pending_block.h"
#include "toolchain/check/structural_conformance.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/sem_ir/constant.h"
#include "toolchain/sem_ir/copy_on_write_block.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/inst_categories.h"
#include "toolchain/sem_ir/inst_kind.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/type.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

// TODO: This contains a lot of recursion. Consider removing it in order to
// prevent accidents.
// NOLINTBEGIN(misc-no-recursion)

namespace Carbon::Check {

// Returns the instruction that a storage argument refers to, looking through
// the blocks that compute it. While an action is performed in a specific, also
// looks through a splice in the template's body, which has a value there.
static auto ResolveStorageArg(Context& context, SemIR::InstId storage_arg_id)
    -> SemIR::InstId {
  const auto& sem_ir = context.sem_ir();
  while (true) {
    auto inst = sem_ir.insts().Get(storage_arg_id);
    if (auto splice_block = inst.TryAs<SemIR::SpliceBlock>()) {
      storage_arg_id = splice_block->result_id;
      continue;
    }
    auto splice_inst = inst.TryAs<SemIR::SpliceInst>();
    if (!splice_inst) {
      return storage_arg_id;
    }
    auto specific = context.delayed_action_specific();
    auto [const_ir, const_id] = SemIR::GetConstantValueInSpecific(
        sem_ir, specific.specific_id, sem_ir, splice_inst->inst_id,
        specific.pack_index);
    CARBON_CHECK(const_ir == &sem_ir, "Storage in another file");
    if (!const_id.is_concrete() || const_id == SemIR::ErrorInst::ConstantId) {
      return storage_arg_id;
    }
    storage_arg_id =
        sem_ir.constant_values().GetInstAs<SemIR::InstValue>(const_id).inst_id;
  }
}

auto IsRawStorage(Context& context, SemIR::InstId lhs_id) -> bool {
  // T may itself adapt a MaybeUnformed type. In that case, looking for
  // the qualifier on both sides cannot distinguish MaybeUnformed(T) from T.
  auto count_layers = [&](SemIR::TypeId type_id) {
    int count = 0;
    while (true) {
      type_id = context.types().GetTransitiveAdaptedType(type_id);
      auto qual = context.types().TryGetAs<SemIR::AnyQualifiedType>(type_id);
      if (!qual) {
        return count;
      }
      if (qual->kind == SemIR::MaybeUnformedType::Kind) {
        ++count;
      }
      type_id = context.types().GetTypeIdForTypeInstId(qual->inner_id);
    }
  };

  // An instruction of a template's body has a type that can be symbolic in the
  // parameters of the template, which hides the layers that they add.
  auto type_in_specific = [&](SemIR::InstId inst_id) {
    return SemIR::GetTypeOfInstInSpecific(
        context.sem_ir(), context.delayed_action_specific().specific_id,
        inst_id);
  };

  // Compatible casts are views of the same storage. A live object can be
  // viewed as MaybeUnformed and back, so compare only the endpoints.
  auto view_type_id = SemIR::TypeId::None;
  auto source_type_id = SemIR::TypeId::None;
  // In an assignment action the cast can itself be the result of a
  // conversion action in this specific. Inspect it without changing the
  // pending instructions that evaluate the left operand.
  while (true) {
    lhs_id = ResolveStorageArg(context, lhs_id);
    auto inst = context.insts().Get(lhs_id);
    if (auto converted = inst.TryAs<SemIR::Converted>()) {
      lhs_id = converted->result_id;
    } else if (auto specific = inst.TryAs<SemIR::SpecificInst>();
               specific && specific->specific_id ==
                               context.delayed_action_specific().specific_id) {
      lhs_id = specific->inst_id;
    } else if (auto cast = inst.TryAs<SemIR::AsCompatible>()) {
      if (!view_type_id.has_value()) {
        view_type_id = type_in_specific(lhs_id);
      }
      lhs_id = cast->source_id;
      source_type_id = type_in_specific(lhs_id);
    } else {
      return source_type_id.has_value() &&
             count_layers(source_type_id) > count_layers(view_type_id);
    }
  }
}

// Updates the storage argument of an initializer to refer to the storage of the
// given conversion target. Consumes the target's `storage_id` instruction and
// returns a reference instruction that should be used to refer to the storage
// of the initializer.
//
// - If `target.storage_id` is None or the initializing expression `init_id`
//   doesn't have a storage argument, has no effect.
// - If `init_id`'s storage argument refers to a temporary, overwrites it with
//   the inst at `target.storage_id`. In an action, that temporary is the
//   specific's own, not an instruction of the template's body.
// - Otherwise, `init_id`'s storage argument is assumed to have already been set
//   to the correct storage when the instruction was created.
static auto OverwriteTemporaryStorageArg(Context& context,
                                         SemIR::InstId init_id,
                                         const ConversionTarget& target)
    -> SemIR::InstId {
  CARBON_CHECK(target.is_initializer());
  if (!target.storage_id.has_value()) {
    return SemIR::InstId::None;
  }
  auto storage_arg_id = FindStorageArgForInitializer(context.sem_ir(), init_id);
  if (!storage_arg_id.has_value() || storage_arg_id == target.storage_id) {
    // This instruction does not refer to a nested storage argument, or already
    // refers to the correct storage.
    return target.storage_id;
  }

  storage_arg_id = ResolveStorageArg(context, storage_arg_id);
  if (context.insts().Is<SemIR::TemporaryStorage>(storage_arg_id) &&
      storage_arg_id != target.storage_id) {
    // Replace the temporary in the storage argument with a reference to our
    // target.
    return target.storage_access_block->MergeReplacing(storage_arg_id,
                                                       target.storage_id);
  }

  // Something else is already in the storage argument: leave it alone.
  // TODO: Should this happen?
  // TODO: Should we return the InstId we found in the storage argument
  // instead of the target's storage?
  return target.storage_id;
}

// Walks an expression that might be an initializing expression or might have a
// compound form that contains initializing expressions, and visits each storage
// argument found therein that is a temporary or a splice, in the order of
// evaluation. In a template, an expression that is known only in each specific
// can be an initializing expression there, so its splice is visited too.
static auto VisitAllTemporaryStorageArgs(
    Context& context, SemIR::InstId outer_init_id,
    llvm::function_ref<auto(SemIR::InstId)->void> visit) -> void {
  const auto& sem_ir = context.sem_ir();
  // In an action, the elements of a literal in the template's body are
  // interpreted in the specific.
  auto specific_id = context.delayed_action_specific().specific_id;
  // The expressions to walk, and the splices to visit after the expressions
  // that follow them in the list.
  struct WorkItem {
    SemIR::InstId inst_id;
    bool is_splice = false;
  };
  llvm::SmallVector<WorkItem> worklist = {{.inst_id = outer_init_id}};
  while (!worklist.empty()) {
    auto [init_id, is_splice] = worklist.pop_back_val();
    if (is_splice) {
      visit(init_id);
      continue;
    }

    // For a tuple or struct literal, visit its elements. In a specific, an
    // action refers to a literal of the template's body through a
    // `SpecificInst`, and the literal's elements are instructions of the body.
    auto literal_id = init_id;
    if (auto specific_inst =
            context.insts().TryGetAsIfValid<SemIR::SpecificInst>(init_id)) {
      literal_id = specific_inst->inst_id;
    }
    if (auto compound_lit_inst =
            context.insts().TryGetAsIfValid<SemIR::AnyCompoundLiteral>(
                literal_id)) {
      // Reverse the elements so we pop them in order.
      for (auto element_id : llvm::reverse(
               context.inst_blocks().Get(compound_lit_inst->elements_id))) {
        worklist.push_back({.inst_id = element_id});
      }
      continue;
    }

    auto category =
        SemIR::GetExprCategory(sem_ir, init_id, &sem_ir, specific_id);
    if (category == SemIR::ExprCategory::Dependent &&
        !specific_id.has_value()) {
      auto splice_id = ResolveStorageArg(context, init_id);
      if (auto splice =
              context.insts().TryGetAs<SemIR::SpliceInst>(splice_id)) {
        worklist.push_back({.inst_id = splice_id, .is_splice = true});
        // The result of a conversion can be the source, which is evaluated
        // before the splice.
        if (auto conversion = context.insts().TryGetAs<SemIR::ConvertAction>(
                splice->inst_id)) {
          worklist.push_back({.inst_id = conversion->inst_id});
        }
      }
      continue;
    }

    // If it's not an initializing expression, it doesn't have a storage
    // argument.
    if (!SemIR::IsInitializerCategory(category)) {
      continue;
    }

    // For anything else, check for a storage argument, skipping storage that
    // has already been populated.
    auto [storage_ir, storage_arg_id] =
        SemIR::FindStorageArgForInitializerInSpecific(sem_ir, init_id, sem_ir,
                                                      specific_id);
    if (storage_arg_id.has_value()) {
      CARBON_CHECK(storage_ir == &sem_ir, "Storage in another file");
      storage_arg_id = ResolveStorageArg(context, storage_arg_id);
      if (context.insts().IsOneOf<SemIR::TemporaryStorage, SemIR::SpliceInst>(
              storage_arg_id)) {
        visit(storage_arg_id);
      }
    }
  }
}

auto SpliceTemporaryStorageArgs(Context& context, SemIR::InstId init_id)
    -> void {
  VisitAllTemporaryStorageArgs(
      context, init_id, [&](SemIR::InstId storage_arg_id) {
        auto storage =
            context.insts().TryGetAs<SemIR::TemporaryStorage>(storage_arg_id);
        if (!storage) {
          return;
        }
        auto action_id = AddDependentActionInst<SemIR::TemporaryStorageAction>(
            context, context.insts().GetCanonicalLocId(storage_arg_id),
            {.type_id = SemIR::InstType::TypeId,
             .storage_type_inst_id =
                 context.types().GetTypeInstId(storage->type_id)});
        ReplaceInstBeforeConstantUse(
            context, storage_arg_id,
            SemIR::SpliceInst{.type_id = storage->type_id,
                              .inst_id = action_id});
      });
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::TemporaryStorageAction action) -> SemIR::InstId {
  return AddInst<SemIR::TemporaryStorage>(
      context, loc_id,
      {.type_id = context.types().GetTypeIdForTypeInstId(
           action.storage_type_inst_id)});
}

// Places the pending instructions in `block`, which compute the storage that
// `init_id` is about to initialize, in front of the first storage argument of
// `init_id` in the order of evaluation. Initializers are evaluated before they
// are converted, and the elements of a literal are converted in the order of
// the destination's fields, so the instructions would otherwise be added too
// late for some of them. If there is no storage argument, they stay pending.
static auto PlacePendingStorage(Context& context, SemIR::InstId init_id,
                                PendingBlock* block) -> void {
  if (!block || block->insts().empty()) {
    return;
  }
  VisitAllTemporaryStorageArgs(
      context, init_id, [&](SemIR::InstId storage_arg_id) {
        if (!block->insts().empty()) {
          auto copy = context.insts().GetWithLocId(storage_arg_id);
          // `storage_arg_id` takes the location of its copy.
          copy.loc_id = context.insts().GetCanonicalLocId(storage_arg_id);
          auto copy_id = AddInstInNoBlock(context, copy);
          block->AddInstId(copy_id);
          block->MergeReplacing(storage_arg_id, copy_id);
        }
      });
}

// Materializes and returns a temporary initialized from the initializer
// `init_id`. If `init_id` has a storage arg, it must be a `TemporaryStorage`;
// if not, this function allocates one for it.
static auto MaterializeTemporary(Context& context, SemIR::LocId loc_id,
                                 SemIR::InstId init_id) -> SemIR::InstId {
  auto& sem_ir = context.sem_ir();
  auto category = SemIR::GetExprCategory(sem_ir, init_id);
  CARBON_CHECK(SemIR::IsInitializerCategory(category));
  auto init = sem_ir.insts().Get(init_id);
  auto storage_id = FindStorageArgForInitializer(sem_ir, init_id);
  auto init_loc_id = GetInstLocationOrFallback(context, init_id, loc_id);
  if (!storage_id.has_value()) {
    CARBON_CHECK(category == SemIR::ExprCategory::ReprInitializing);
    // The initializer has no storage arg, but we want to produce an ephemeral
    // reference, so we need to allocate temporary storage.
    storage_id = AddInst<SemIR::TemporaryStorage>(context, init_loc_id,
                                                  {.type_id = init.type_id()});
  }

  CARBON_CHECK(
      (sem_ir.insts().IsOneOf<SemIR::TemporaryStorage, SemIR::SpliceInst>(
          ResolveStorageArg(context, storage_id))),
      "Storage arg for initializer does not contain a temporary; "
      "initialized multiple times? Have {0}",
      sem_ir.insts().Get(storage_id));
  return AddInstWithCleanup<SemIR::Temporary>(context, init_loc_id,
                                              {.type_id = init.type_id(),
                                               .storage_id = storage_id,
                                               .init_id = init_id});
}

// Discards the initializer `init_id`. If `init_id` intrinsically writes to
// memory, this materializes a temporary for it and starts its lifetime.
//
// TODO: We should probably start its lifetime unconditionally, because
// types with by-copy representations can still have nontrivial destructors.
static auto DiscardInitializer(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId init_id) -> void {
  auto& sem_ir = context.sem_ir();
  auto storage_id = FindStorageArgForInitializer(sem_ir, init_id);
  if (!storage_id.has_value()) {
    CARBON_CHECK(SemIR::GetExprCategory(sem_ir, init_id) ==
                 SemIR::ExprCategory::ReprInitializing);
    return;
  }

  // init_id writes to temporary storage, so we need to materialize a temporary
  // for it.
  MaterializeTemporary(context, loc_id, init_id);
}

// If `expr_id` is an initializer, materializes it and returns the resulting
// ephemeral reference expression. Otherwise, returns `expr_id`.
static auto MaterializeIfInitializer(Context& context, SemIR::LocId loc_id,
                                     SemIR::InstId expr_id) -> SemIR::InstId {
  auto category = SemIR::GetExprCategory(context.sem_ir(), expr_id);
  if (SemIR::IsInitializerCategory(category)) {
    return MaterializeTemporary(context, loc_id, expr_id);
  }
  if (category == SemIR::ExprCategory::Dependent) {
    // In a template, the category can depend on a parameter, as for
    // `x as {.a: i32}` that calls a class's `impl` of `Core.As`, which returns
    // an initializer in that specific. Each specific materializes such an
    // initializer before its elements are accessed.
    return AddDependentActionSplice<SemIR::ConvertToCategoryAction>(
        context, loc_id,
        {.type_id = SemIR::InstType::TypeId,
         .inst_id = expr_id,
         .conversion_kind = ConversionTarget::Kind::ValueOrRef},
        context.types().GetTypeInstId(context.insts().Get(expr_id).type_id()));
  }
  return expr_id;
}

// Helper to allow `MakeElementAccessInst` to call `AddInst` with either a
// `PendingBlock` or `Context` (defined in `inst.h`).
template <typename AccessInstT>
static auto AddInst(PendingBlock& block, SemIR::LocId loc_id, AccessInstT inst)
    -> SemIR::InstId {
  return block.AddInst<AccessInstT>(loc_id, inst);
}

// Creates and adds an instruction to perform element access into an aggregate.
template <typename AccessInstT, typename InstBlockT>
static auto MakeElementAccessInst(Context& context, SemIR::LocId loc_id,
                                  SemIR::InstId aggregate_id,
                                  SemIR::TypeId elem_type_id, InstBlockT& block,
                                  size_t i) -> SemIR::InstId {
  if (!aggregate_id.has_value()) {
    return SemIR::InstId::None;
  }
  if constexpr (std::is_same_v<AccessInstT, SemIR::ArrayIndex>) {
    // TODO: Add a new instruction kind for indexing an array at a constant
    // index so that we don't need an integer literal instruction here, and
    // remove this special case.
    auto index_id = block.template AddInst<SemIR::IntValue>(
        loc_id, {.type_id = GetSingletonType(context,
                                             SemIR::IntLiteralType::TypeInstId),
                 .int_id = context.ints().Add(static_cast<int64_t>(i))});
    return AddInst<AccessInstT>(block, loc_id,
                                {elem_type_id, aggregate_id, index_id});
  } else {
    return AddInst<AccessInstT>(
        block, loc_id, {elem_type_id, aggregate_id, SemIR::ElementIndex(i)});
  }
}

// Get the conversion target kind to use when initializing an element of an
// aggregate.
static auto GetAggregateElementConversionTargetKind(SemIR::File& sem_ir,
                                                    ConversionTarget target)
    -> ConversionTarget::Kind {
  // If we're forming an initializer, then we want an initializer for each
  // element.
  if (target.is_initializer()) {
    // Perform a final destination store if we're performing an in-place
    // initialization. If that depends on a specific, this is an aggregate with
    // one element. In each specific, it has the same initializing
    // representation as the element, or the element has no value. So the
    // initializer of the element is enough.
    auto init_repr = SemIR::InitRepr::ForType(sem_ir, target.type_id);
    if (init_repr.kind == SemIR::InitRepr::InPlace) {
      return ConversionTarget::Kind::InPlaceInitializing;
    }
    return ConversionTarget::Kind::Initializing;
  }

  // Otherwise, we want a value representation for each element.
  return ConversionTarget::Kind::Value;
}

namespace {
// The elements of the aggregate literal that a conversion is converting from.
struct LiteralElements {
  // The block containing the elements of the literal, or `None` if we're not
  // converting from a literal.
  SemIR::InstBlockId elems_id = SemIR::InstBlockId::None;
  // If the literal is an instruction within a generic that we're converting on
  // behalf of a specific, the specific in which the elements should be
  // interpreted. Otherwise `None`.
  SemIR::SpecificId specific_id = SemIR::SpecificId::None;

  // Returns whether the aggregate expression was a literal.
  auto has_value() const -> bool { return elems_id.has_value(); }
};
}  // namespace

// If we're converting from an aggregate literal of kind `LiteralInstT`, returns
// its elements, so that we can convert them directly instead of forming the
// aggregate and indexing into it. When performing a conversion as an action
// within a specific, the literal is wrapped in a `SpecificInst`, and its
// elements are instructions within the generic, so the specific is returned
// along with them. Otherwise, returns no elements.
template <typename LiteralInstT>
static auto GetAggregateLiteralElements(Context& context,
                                        SemIR::InstId value_id)
    -> LiteralElements {
  auto value = context.insts().Get(value_id);

  // Look through a `SpecificInst`, which is used to refer to an instruction
  // from a generic while performing an action within a specific.
  auto specific_id = SemIR::SpecificId::None;
  if (auto specific_inst = value.TryAs<SemIR::SpecificInst>()) {
    specific_id = specific_inst->specific_id;
    LoadImportRef(context, specific_inst->inst_id);
    value = context.insts().Get(specific_inst->inst_id);
  }

  if (auto literal = value.TryAs<LiteralInstT>()) {
    return {.elems_id = literal->elements_id, .specific_id = specific_id};
  }

  return {};
}

// Converts an element of one aggregate so that it can be used as an element of
// another aggregate.
//
// For the source: `src_id` is the source aggregate, `src_elem_type` is the
// element type, `src_field_index` is the index, and `SourceAccessInstT` is the
// kind of instruction used to access the source element.
//
// For the target: `kind` is the kind of conversion or initialization,
// `target_elem_type` is the element type. For initialization, `target_id` is
// the destination, `target_block` is a pending block for target location
// calculations that will be spliced as the return slot of the initializer if
// necessary, `target_field_index` is the index, and `TargetAccessInstT` is the
// kind of instruction used to access the destination element.
template <typename SourceAccessInstT, typename TargetAccessInstT>
static auto ConvertAggregateElement(
    Context& context, SemIR::LocId loc_id, SemIR::InstId src_id,
    SemIR::TypeInstId src_elem_type_inst, const LiteralElements& src_literal,
    ConversionTarget::Kind kind, SemIR::InstId target_id,
    SemIR::TypeInstId target_elem_type_inst, PendingBlock* target_block,
    size_t src_field_index, size_t target_field_index, bool diagnose)
    -> SemIR::InstId {
  auto src_elem_type =
      context.types().GetTypeIdForTypeInstId(src_elem_type_inst);
  auto target_elem_type =
      context.types().GetTypeIdForTypeInstId(target_elem_type_inst);

  // Compute the location of the source element. This goes into the current code
  // block, not into the target block.
  // TODO: Ideally we would discard this instruction if it's unused.
  auto src_elem_id = SemIR::InstId::None;
  if (!src_literal.has_value()) {
    src_elem_id = MakeElementAccessInst<SourceAccessInstT>(
        context, loc_id, src_id, src_elem_type, context, src_field_index);
  } else {
    src_elem_id =
        context.inst_blocks().Get(src_literal.elems_id)[src_field_index];
    if (src_literal.specific_id.has_value()) {
      // The literal is an instruction in a generic, and so are its elements.
      // Refer to the corresponding instruction in the specific instead.
      src_elem_id =
          AddSpecificInst(context, src_elem_id, src_literal.specific_id);
    }
  }

  // If we're performing a conversion rather than an initialization, we won't
  // have or need a target. The element conversion inherits the aggregate
  // conversion's `diagnose`, so that a conversion a caller only tests (an
  // `overload fn` probe) tests its elements without diagnosing either.
  ConversionTarget target = {
      .kind = kind, .type_id = target_elem_type, .diagnose = diagnose};
  if (!target.is_initializer()) {
    return Convert(context, loc_id, src_elem_id, target);
  }

  // Compute the location of the target element and initialize it.
  PendingBlock::DiscardUnusedInstsScope scope(target_block);
  target.storage_access_block = target_block;
  target.storage_id = MakeElementAccessInst<TargetAccessInstT>(
      context, loc_id, target_id, target_elem_type, *target_block,
      target_field_index);
  return Convert(context, loc_id, src_elem_id, target);
}

// Returns whether a conversion that would allocate its own temporary storage
// for an aggregate value depends on a template parameter. The temporary is a
// storage root that the conversion creates after the source's elements, so an
// element whose in-place initializer is resolved for each instantiation, such
// as a call of a template that returns an aggregate, would be redirected in the
// specific to a root that follows it. Such a conversion is instead left to
// `Convert`, which defers it as one action, so that each specific allocates
// the temporary as a concrete conversion does.
static auto IsTemplateDependentValueTemporary(Context& context,
                                              SemIR::InstId value_id,
                                              SemIR::TypeId target_type_id)
    -> bool {
  return OperandDependence(context.sem_ir(), SemIR::MetaInstId(value_id)) ==
             SemIR::ConstantDependence::Template ||
         OperandDependence(context.sem_ir(), target_type_id) ==
             SemIR::ConstantDependence::Template;
}

namespace {
// A walk over a template-dependent constant and the template-dependent
// constants that it names, which finds whether one of them splices in the
// result of a template action: a produced type or value, such as `T.Item` or
// `M + 1`. The walk follows a constant's type and its operands: the elements
// of a block, the field types of a struct type and the arguments of a
// specific. An operand that names a facet type is counted as such a splice,
// because the walk does not follow its constraints.
class TemplateSpliceWalk {
 public:
  explicit TemplateSpliceWalk(Context* context) : context_(context) {}

  // Returns whether the constant value of `inst_id`, or a template-dependent
  // constant that it names, is a splice or an action.
  auto Run(SemIR::InstId inst_id) -> bool {
    Add(inst_id);
    while (!insts_.empty()) {
      auto const_inst_id = insts_.pop_back_val();
      if (!seen_.Insert(const_inst_id).is_inserted()) {
        continue;
      }
      auto inst = context_->insts().Get(const_inst_id);
      if (inst.Is<SemIR::SpliceInst>() || inst.kind().is_action()) {
        return true;
      }
      if (inst.type_id().has_value()) {
        Add(context_->types().GetTypeInstId(inst.type_id()));
      }
      for (auto arg : {inst.arg0_and_kind(), inst.arg1_and_kind()}) {
        if (arg.Dispatch<bool>([&](auto id) { return AddOperand(id); })) {
          return true;
        }
      }
    }
    return false;
  }

 private:
  // Adds the constant value of `inst_id` if it depends on a template
  // parameter.
  auto Add(SemIR::InstId inst_id) -> void {
    if (!inst_id.has_value()) {
      return;
    }
    auto const_id = context_->constant_values().Get(inst_id);
    if (const_id.is_symbolic() &&
        context_->constant_values().GetSymbolicConstant(const_id).dependence ==
            SemIR::ConstantDependence::Template) {
      insts_.push_back(context_->constant_values().GetInstId(const_id));
    }
  }

  // Overloads of `AddOperand` for each kind of operand that names a constant,
  // a block or a specific. Each returns whether the operand counts as a splice
  // itself. By default, an operand names none, such as a name, an index or an
  // entity.
  template <typename IdT>
  auto AddOperand(IdT /*id*/) -> bool {
    return false;
  }

  auto AddOperand(SemIR::InstId inst_id) -> bool {
    Add(inst_id);
    return false;
  }

  auto AddOperand(SemIR::TypeInstId inst_id) -> bool {
    Add(inst_id);
    return false;
  }

  auto AddOperand(SemIR::MetaInstId inst_id) -> bool {
    Add(inst_id);
    return false;
  }

  auto AddOperand(SemIR::InstBlockId block_id) -> bool {
    if (block_id.has_value()) {
      for (auto inst_id : context_->inst_blocks().Get(block_id)) {
        Add(inst_id);
      }
    }
    return false;
  }

  auto AddOperand(SemIR::StructTypeFieldsId fields_id) -> bool {
    for (auto field : context_->struct_type_fields().Get(fields_id)) {
      Add(field.type_inst_id);
    }
    return false;
  }

  auto AddOperand(SemIR::SpecificId specific_id) -> bool {
    if (specific_id.has_value()) {
      AddOperand(context_->specifics().Get(specific_id).args_id);
    }
    return false;
  }

  auto AddOperand(SemIR::DeclaredFacetTypeId /*facet_type_id*/) -> bool {
    return true;
  }

  auto AddOperand(SemIR::SpecificInterfaceId /*specific_interface_id*/)
      -> bool {
    return true;
  }

  Context* context_;
  // The constants still to test, and the constants that have been tested.
  llvm::SmallVector<SemIR::InstId> insts_;
  Set<SemIR::InstId, 16> seen_;
};
}  // namespace

// Returns whether the type `type_id` holds, directly or as an element of an
// array, struct, tuple or class, a part that is known only in each specific of
// the generic that names it: an array whose bound depends on a template
// parameter, which can be initialized from a list of values only once its
// bound is known, or a produced type, such as `T.Item`, `T.Item*` or
// `C(M + 1)`, which splices in the result of a template action. In the type of
// a class's field, such as `var c: T.Item;` in a class template `D(T)`, the
// action is one of the class's generic, which the specifics of another
// generic that forms `D(T)` do not perform, so a conversion to the field's
// type made there is not resolved in those specifics.
static auto HoldsPerInstantiationPart(Context& context, SemIR::LocId loc_id,
                                      SemIR::TypeId type_id) -> bool {
  // Such a type depends on a template parameter itself.
  if (OperandDependence(context.sem_ir(), type_id) !=
      SemIR::ConstantDependence::Template) {
    return false;
  }
  auto type_inst_id = context.types().GetTypeInstId(type_id);
  CARBON_KIND_SWITCH(context.types().GetAsInst(type_id)) {
    case CARBON_KIND(SemIR::ArrayType array_type): {
      return OperandDependence(context.sem_ir(), array_type.bound_id) ==
                 SemIR::ConstantDependence::Template ||
             HoldsPerInstantiationPart(context, loc_id,
                                       context.types().GetTypeIdForTypeInstId(
                                           array_type.element_type_inst_id));
    }
    case CARBON_KIND(SemIR::StructType struct_type): {
      return llvm::any_of(
          context.struct_type_fields().Get(struct_type.fields_id),
          [&](const SemIR::StructTypeField& field) {
            return HoldsPerInstantiationPart(
                context, loc_id,
                context.types().GetTypeIdForTypeInstId(field.type_inst_id));
          });
    }
    case CARBON_KIND(SemIR::TupleType tuple_type): {
      return llvm::any_of(
          context.types().GetBlockAsTypeIds(
              context.inst_blocks().Get(tuple_type.type_elements_id)),
          [&](SemIR::TypeId elem_type_id) {
            return HoldsPerInstantiationPart(context, loc_id, elem_type_id);
          });
    }
    case CARBON_KIND(SemIR::ClassType class_type): {
      // A class whose arguments splice in an action's result, such as
      // `C(M + 1)`, is a produced type.
      if (TemplateSpliceWalk(&context).Run(type_inst_id)) {
        return true;
      }
      // The class's object representation is read from its specific's
      // definition, which completing the class resolves; a class held by a
      // complete type is complete already.
      if (!TryToCompleteType(context, type_id, loc_id)) {
        return false;
      }
      auto object_repr_id =
          context.classes()
              .Get(class_type.class_id)
              .GetObjectRepr(context.sem_ir(), class_type.specific_id);
      return object_repr_id.has_value() &&
             object_repr_id != SemIR::ErrorInst::TypeId &&
             HoldsPerInstantiationPart(context, loc_id, object_repr_id);
    }
    default:
      // Any other type, such as `T.Item` itself, `T.Item*` or `const T.Item`,
      // holds such a part when it names a splice.
      return TemplateSpliceWalk(&context).Run(type_inst_id);
  }
}

// Performs a conversion from a tuple to an array type. This function only
// converts the type, and does not perform a final conversion to the requested
// expression category.
static auto ConvertTupleToArray(Context& context, SemIR::LocId loc_id,
                                SemIR::TupleType tuple_type,
                                SemIR::ArrayType array_type,
                                SemIR::InstId value_id, ConversionTarget target)
    -> SemIR::InstId {
  auto& sem_ir = context.sem_ir();
  auto tuple_elem_types = sem_ir.inst_blocks().Get(tuple_type.type_elements_id);

  auto value_loc_id = GetInstLocationOrFallback(context, value_id, loc_id);

  // If we're initializing from a tuple literal, we will use its elements
  // directly. Otherwise, materialize a temporary if needed and index into the
  // result.
  auto literal =
      GetAggregateLiteralElements<SemIR::TupleLiteral>(context, value_id);
  if (!literal.has_value()) {
    value_id = MaterializeIfInitializer(context, loc_id, value_id);
  }

  // Check that the tuple is the right size.
  std::optional<uint64_t> array_bound =
      sem_ir.GetZExtIntValue(array_type.bound_id);
  if (!array_bound) {
    // TODO: Should this fall back to using `ImplicitAs`?
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(ArrayInitDependentBound, Error,
                        "cannot initialize array with dependent bound from a "
                        "list of initializers");
      context.emitter().Emit(value_loc_id, ArrayInitDependentBound);
    }
    return SemIR::ErrorInst::InstId;
  }
  if (tuple_elem_types.size() != array_bound) {
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(ArrayInitFromLiteralArgCountMismatch, Error,
                        "cannot initialize array of {0} element{0:s} from {1} "
                        "initializer{1:s}",
                        Diagnostics::IntAsSelect, Diagnostics::IntAsSelect);
      CARBON_DIAGNOSTIC(
          ArrayInitFromExprArgCountMismatch, Error,
          "cannot initialize array of {0} element{0:s} from tuple "
          "with {1} element{1:s}",
          Diagnostics::IntAsSelect, Diagnostics::IntAsSelect);
      context.emitter().Emit(value_loc_id,
                             literal.has_value()
                                 ? ArrayInitFromLiteralArgCountMismatch
                                 : ArrayInitFromExprArgCountMismatch,
                             *array_bound, tuple_elem_types.size());
    }
    return SemIR::ErrorInst::InstId;
  }

  // The bound and the element count are checked above, where the function is
  // defined; the elements are converted for each instantiation.
  if (!target.storage_id.has_value() &&
      IsTemplateDependentValueTemporary(context, value_id, target.type_id)) {
    return value_id;
  }

  PendingBlock target_block_storage(&context);
  PendingBlock* target_block = target.storage_access_block
                                   ? target.storage_access_block
                                   : &target_block_storage;

  // Arrays are always initialized in-place. Allocate a temporary as the
  // destination for the array initialization if we weren't given one.
  SemIR::InstId return_slot_arg_id = target.storage_id;
  if (!target.storage_id.has_value()) {
    return_slot_arg_id = target_block->AddInst<SemIR::TemporaryStorage>(
        value_loc_id, {.type_id = target.type_id});
  }
  if (literal.has_value()) {
    PlacePendingStorage(context, value_id, target_block);
  }

  // Initialize each element of the array from the corresponding element of the
  // tuple.
  // TODO: Annotate diagnostics coming from here with the array element index,
  // if initializing from a tuple literal.
  llvm::SmallVector<SemIR::InstId> inits;
  inits.reserve(*array_bound + 1);
  for (auto [i, src_type_inst_id] : llvm::enumerate(
           context.types().GetBlockAsTypeInstIds(tuple_elem_types))) {
    // TODO: This call recurses back into conversion. Switch to an iterative
    // approach.
    auto init_id =
        ConvertAggregateElement<SemIR::TupleAccess, SemIR::ArrayIndex>(
            context, value_loc_id, value_id, src_type_inst_id, literal,
            ConversionTarget::Kind::InPlaceInitializing, return_slot_arg_id,
            array_type.element_type_inst_id, target_block, i, i,
            target.diagnose);
    if (init_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    inits.push_back(init_id);
  }

  // Flush the temporary here if we didn't insert it earlier, so we can add a
  // reference to the return slot.
  target_block->InsertHere();
  return AddInst<SemIR::ArrayInit>(context, value_loc_id,
                                   {.type_id = target.type_id,
                                    .inits_id = sem_ir.inst_blocks().Add(inits),
                                    .dest_id = return_slot_arg_id});
}

// Converts the pack literal of a call's run of arguments to the value of the
// pack that it initializes. Each argument is converted to a value of the
// element type, and a pack value holds its elements' values as they are, so no
// element is copied: "the Nth iteration of the pack expansion will initialize
// the Nth element of the named pack from the Nth scrutinee"
// (docs/design/variadics.md, "Pack expansion patterns"). This only converts the
// type, and produces a value.
static auto ConvertPackLiteralToPack(Context& context,
                                     SemIR::PackLiteral literal,
                                     SemIR::PackType pack_type,
                                     SemIR::InstId value_id,
                                     ConversionTarget target) -> SemIR::InstId {
  auto elements = context.inst_blocks().Get(literal.elements_id);
  // Deduction made the pack's arity the literal's element count.
  CARBON_CHECK(
      context.sem_ir().GetZExtIntValue(pack_type.arity_id) == elements.size(),
      "Pack literal of {0} elements converted to {1}", elements.size(),
      target.type_id);
  llvm::SmallVector<SemIR::InstId> value_ids;
  value_ids.reserve(elements.size());
  for (auto [index, element_id] : llvm::enumerate(elements)) {
    // The `index`th element of a pack of different types has the `index`th type
    // of its pack of types.
    auto element_type_id = GetPackElementTypeId(context, pack_type, index);
    auto converted_id = Convert(context, SemIR::LocId(element_id), element_id,
                                {.kind = ConversionTarget::Kind::Value,
                                 .type_id = element_type_id,
                                 .diagnose = target.diagnose});
    if (converted_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    value_ids.push_back(converted_id);
  }
  return AddInst<SemIR::PackValue>(
      context, SemIR::LocId(value_id),
      {.type_id = target.type_id,
       .elements_id = context.inst_blocks().Add(value_ids)});
}

// Returns whether a cleanup other than a delayed action's was registered since
// `depth`, in the body of a pack element conversion. If not, drops the cleanups
// of delayed actions, so their temporaries are not destroyed: the body is
// performed once per element, so they would be destroyed for the last element
// only. No test reaches a delayed action here, because template each-bindings
// are not supported yet.
static auto HasCleanupsBesidesActionsSince(Context& context,
                                           ScopeStack::CleanupScopeDepth depth)
    -> bool {
  auto cleanup_ids = context.scope_stack().GetCleanupsSince(depth);
  if (!llvm::all_of(cleanup_ids, [&](SemIR::InstId cleanup_id) {
        return IsActionCleanup(context, cleanup_id);
      })) {
    return true;
  }
  context.scope_stack().DiscardCleanupsSince(depth);
  return false;
}

// Converts a pack value of type `«U; N»`, such as the value of a pack expansion
// argument, to `«T; N»` when `U` converts to `T` (docs/design/variadics.md,
// "Expansion convertibility"). The result is a pack expansion whose body
// converts the source's element at the pack index; like the argument's own
// expansion, it runs once per element. This only converts the type, and
// produces a value.
static auto ConvertPackToPack(Context& context, SemIR::LocId loc_id,
                              SemIR::PackType src_type,
                              SemIR::PackType target_type,
                              SemIR::InstId value_id, ConversionTarget target)
    -> SemIR::InstId {
  SemIR::LocId value_loc_id(value_id);
  // A compile-time pack that deduction converts is a constant with no location
  // of its own; its conversion is the call's.
  if (!context.insts().GetCanonicalLocId(value_id).has_value()) {
    value_loc_id = loc_id;
  }

  // Deduction made the target's arity the source's.
  CARBON_CHECK(context.constant_values().Get(src_type.arity_id) ==
                   context.constant_values().Get(target_type.arity_id),
               "Pack of arity {0} converted to {1}", src_type.arity_id,
               target.type_id);

  auto cleanup_depth = context.scope_stack().cleanup_scope_depth();
  context.inst_block_stack().Push();
  auto body_block_id = context.inst_block_stack().PeekOrAdd();
  auto index_id = AddInst<SemIR::PackIndex>(
      context, value_loc_id,
      {.type_id =
           GetSingletonType(context, SemIR::IntLiteralType::TypeInstId)});
  // The element types of a pack of different types depend on the pack index.
  auto src_element_type_id =
      GetPackElementType(context, value_loc_id, src_type);
  auto target_element_type_id =
      GetPackElementType(context, value_loc_id, target_type);
  auto element_id = AddInst<SemIR::PackElement>(context, value_loc_id,
                                                {.type_id = src_element_type_id,
                                                 .pack_id = value_id,
                                                 .index_id = index_id});
  auto result_id = Convert(context, value_loc_id, element_id,
                           {.kind = ConversionTarget::Kind::Value,
                            .type_id = target_element_type_id,
                            .diagnose = target.diagnose});
  CARBON_CHECK(context.inst_block_stack().is_current_block_reachable() &&
                   context.inst_block_stack().PeekOrAdd() == body_block_id,
               "Control flow in a pack element conversion");
  bool needs_cleanup = HasCleanupsBesidesActionsSince(context, cleanup_depth);
  context.inst_block_stack().Pop();
  if (result_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  // A temporary in an element conversion would need to be destroyed once per
  // element.
  if (needs_cleanup) {
    if (target.diagnose) {
      context.TODO(value_loc_id,
                   "pack element conversion that needs a cleanup");
    }
    return SemIR::ErrorInst::InstId;
  }
  // A compile-time pack of types or facets, such as the pack `T` of
  // `[... each T: I & J]` that deduction converts to the type of a callee's or
  // an impl's `[... each U: I]`, converts as a facet does to a facet type, to a
  // compile-time pack: the pack of facets whose element is the element
  // conversion checked above, which is a constant.
  if (context.constant_values().Get(value_id).is_constant() &&
      context.constant_values().Get(result_id).is_constant() &&
      context.types().Is<SemIR::FacetType>(src_element_type_id) &&
      context.types().Is<SemIR::FacetType>(target_element_type_id)) {
    return AddInst<SemIR::PackFacetValue>(
        context, value_loc_id,
        {.type_id = target.type_id, .pack_id = value_id});
  }
  return AddInst<SemIR::PackExpansionExpr>(context, value_loc_id,
                                           {.type_id = target.type_id,
                                            .body_block_id = body_block_id,
                                            .result_id = result_id});
}

// Performs a conversion from a function to a C++ function pointer type.
static auto ConvertFunctionToCppPointer(
    Context& context, SemIR::LocId loc_id, SemIR::FunctionType src_type,
    SemIR::CppFunctionPointerType target_type, SemIR::InstId value_id,
    ConversionTarget target) -> SemIR::InstId {
  if (!ExportFunctionToCppPointerConversion(context, value_id, src_type,
                                            target_type, target.diagnose)) {
    return SemIR::ErrorInst::InstId;
  }

  return AddInst<SemIR::CppAddrOfFunction>(
      context, loc_id,
      {.type_id = target.type_id,
       .function_ref_id = value_id,
       .function_id = src_type.function_id});
}

// Initializes a tuple of one pack segment of type `dest_pack` from `value_id`,
// a tuple of one segment of type `src_pack`, or the literal of one pack whose
// elements `literal` holds: "`...` in a tuple literal behaves like a series of
// comma-separated tuple elements" (docs/design/variadics.md, "Pack expansion
// expressions and statements"), so each element of the destination is
// initialized from the source's element at the pack index, once per element, by
// the element type's own initialization.
static auto InitializeTupleSegment(Context& context, SemIR::PackType src_pack,
                                   SemIR::PackType dest_pack,
                                   SemIR::InstId value_id,
                                   const LiteralElements& literal,
                                   ConversionTarget target) -> SemIR::InstId {
  SemIR::LocId value_loc_id(value_id);
  CARBON_CHECK(target.storage_id.has_value(),
               "Tuple with a pack segment initialized without storage");

  // The pack of the source's elements: the literal's one element, or else the
  // tuple itself, whose element at the pack index is the same.
  auto src_id = value_id;
  if (literal.has_value()) {
    src_id = context.inst_blocks().Get(literal.elems_id).front();
    if (literal.specific_id.has_value()) {
      src_id = AddSpecificInst(context, src_id, literal.specific_id);
    }
  }

  auto cleanup_depth = context.scope_stack().cleanup_scope_depth();
  context.inst_block_stack().Push();
  auto body_block_id = context.inst_block_stack().PeekOrAdd();
  auto index_id = AddInst<SemIR::PackIndex>(
      context, value_loc_id,
      {.type_id =
           GetSingletonType(context, SemIR::IntLiteralType::TypeInstId)});
  auto src_elem_id = AddInst<SemIR::PackElement>(
      context, value_loc_id,
      {.type_id = GetPackElementType(context, value_loc_id, src_pack),
       .pack_id = src_id,
       .index_id = index_id});
  auto dest_elem_type_id = GetPackElementType(context, value_loc_id, dest_pack);
  PendingBlock elem_storage_block(&context);
  auto dest_elem_id = elem_storage_block.AddInst<SemIR::PackElement>(
      value_loc_id, {.type_id = dest_elem_type_id,
                     .pack_id = target.storage_id,
                     .index_id = index_id});
  auto init_id = Convert(context, value_loc_id, src_elem_id,
                         {.kind = ConversionTarget::Kind::InPlaceInitializing,
                          .type_id = dest_elem_type_id,
                          .storage_id = dest_elem_id,
                          .storage_access_block = &elem_storage_block,
                          .diagnose = target.diagnose});
  elem_storage_block.InsertHere();
  // The body runs as one straight-line block per element, with no temporary to
  // destroy.
  bool is_straight_line =
      context.inst_block_stack().is_current_block_reachable() &&
      context.inst_block_stack().PeekOrAdd() == body_block_id;
  bool needs_cleanup = HasCleanupsBesidesActionsSince(context, cleanup_depth);
  context.inst_block_stack().Pop();
  if (init_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  if (!is_straight_line || needs_cleanup) {
    if (target.diagnose) {
      context.TODO(value_loc_id, is_straight_line
                                     ? "pack element conversion that needs a "
                                       "cleanup"
                                     : "control flow in a pack expansion");
    }
    return SemIR::ErrorInst::InstId;
  }

  target.storage_access_block->InsertHere();
  return AddInst<SemIR::PackSegmentInit>(context, value_loc_id,
                                         {.type_id = target.type_id,
                                          .body_block_id = body_block_id,
                                          .dest_id = target.storage_id});
}

// Performs a conversion from a tuple to a tuple type. This function only
// converts the type, and does not perform a final conversion to the requested
// expression category.
static auto ConvertTupleToTuple(Context& context, SemIR::LocId loc_id,
                                SemIR::TupleType src_type,
                                SemIR::TupleType dest_type,
                                SemIR::InstId value_id, ConversionTarget target)
    -> SemIR::InstId {
  auto& sem_ir = context.sem_ir();
  auto src_elem_types = sem_ir.inst_blocks().Get(src_type.type_elements_id);
  auto dest_elem_types = sem_ir.inst_blocks().Get(dest_type.type_elements_id);

  auto value_loc_id = GetInstLocationOrFallback(context, value_id, loc_id);

  // If we're initializing from a tuple literal, we will use its elements
  // directly. Otherwise, materialize a temporary if needed and index into the
  // result.
  auto literal =
      GetAggregateLiteralElements<SemIR::TupleLiteral>(context, value_id);
  if (!literal.has_value()) {
    value_id = MaterializeIfInitializer(context, loc_id, value_id);
  }

  // A tuple of one pack segment converts to a tuple of the same one segment,
  // whose elements are as many as the segment's arity: it is initialized by one
  // pack segment initialization, and its value is converted element by element
  // below, its one element being the pack. Matching a segment with other
  // elements or with another arity, "merging" segments
  // (docs/design/variadics.md, "Typechecking pattern matches"), is not
  // implemented.
  auto is_segment = [&](SemIR::InstId elem_type_id) {
    return sem_ir.insts().Is<SemIR::PackType>(elem_type_id);
  };
  if (llvm::any_of(src_elem_types, is_segment) ||
      llvm::any_of(dest_elem_types, is_segment)) {
    if (src_elem_types.size() != 1 || dest_elem_types.size() != 1 ||
        !is_segment(src_elem_types.front()) ||
        !is_segment(dest_elem_types.front()) ||
        context.constant_values().Get(
            sem_ir.insts()
                .GetAs<SemIR::PackType>(src_elem_types.front())
                .arity_id) !=
            context.constant_values().Get(
                sem_ir.insts()
                    .GetAs<SemIR::PackType>(dest_elem_types.front())
                    .arity_id)) {
      if (target.diagnose) {
        context.TODO(value_loc_id,
                     "tuple pack segment matched with other segments");
      }
      return SemIR::ErrorInst::InstId;
    }
    if (target.is_initializer()) {
      return InitializeTupleSegment(
          context,
          sem_ir.insts().GetAs<SemIR::PackType>(src_elem_types.front()),
          sem_ir.insts().GetAs<SemIR::PackType>(dest_elem_types.front()),
          value_id, literal, target);
    }
    // A tuple that is not a literal has no element to convert: its one
    // element is not its first element, and its value is the specific's.
    if (!literal.has_value()) {
      if (src_type.type_elements_id == dest_type.type_elements_id) {
        return value_id;
      }
      if (target.diagnose) {
        context.TODO(value_loc_id,
                     "tuple pack segment matched with other segments");
      }
      return SemIR::ErrorInst::InstId;
    }
  }

  // Check that the tuples are the same size.
  if (src_elem_types.size() != dest_elem_types.size()) {
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(
          TupleInitElementCountMismatch, Error,
          "cannot initialize tuple of {0} element{0:s} from tuple "
          "with {1} element{1:s}",
          Diagnostics::IntAsSelect, Diagnostics::IntAsSelect);
      context.emitter().Emit(value_loc_id, TupleInitElementCountMismatch,
                             dest_elem_types.size(), src_elem_types.size());
    }
    return SemIR::ErrorInst::InstId;
  }

  if (literal.has_value()) {
    PlacePendingStorage(context, value_id, target.storage_access_block);
  }

  ConversionTarget::Kind inner_kind =
      GetAggregateElementConversionTargetKind(sem_ir, target);

  // Initialize each element of the destination from the corresponding element
  // of the source.
  // TODO: Annotate diagnostics coming from here with the element index.
  auto new_block =
      literal.elems_id.has_value()
          ? SemIR::CopyOnWriteInstBlock(&sem_ir, literal.elems_id)
          : SemIR::CopyOnWriteInstBlock(
                &sem_ir, SemIR::CopyOnWriteInstBlock::UninitializedBlock{
                             src_elem_types.size()});
  for (const auto& [i, src_type_inst_id, dest_type_inst_id] : llvm::enumerate(
           context.types().GetBlockAsTypeInstIds(src_elem_types),
           context.types().GetBlockAsTypeInstIds(dest_elem_types))) {
    // TODO: This call recurses back into conversion. Switch to an iterative
    // approach.
    auto init_id =
        ConvertAggregateElement<SemIR::TupleAccess, SemIR::TupleAccess>(
            context, value_loc_id, value_id, src_type_inst_id, literal,
            inner_kind, target.storage_id, dest_type_inst_id,
            target.storage_access_block, i, i, target.diagnose);
    if (init_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    new_block.Set(i, init_id);
  }

  if (target.is_initializer()) {
    target.storage_access_block->InsertHere();
    return AddInst<SemIR::TupleInit>(context, value_loc_id,
                                     {.type_id = target.type_id,
                                      .elements_id = new_block.id(),
                                      .dest_id = target.storage_id});
  } else {
    return AddInst<SemIR::TupleValue>(
        context, value_loc_id,
        {.type_id = target.type_id, .elements_id = new_block.id()});
  }
}

// Converts a tuple of elements that are convertible to `type` into a `type`
// that is a tuple of types.
static auto ConvertTupleToType(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId value_id,
                               SemIR::TypeId value_type_id,
                               ConversionTarget target) -> SemIR::TypeInstId {
  auto value_const_id = context.constant_values().Get(value_id);
  if (value_const_id == SemIR::ErrorInst::ConstantId) {
    return SemIR::ErrorInst::TypeInstId;
  }
  if (!value_const_id.is_constant()) {
    // Types are constants. The input value must have a constant value to
    // convert.
    return SemIR::TypeInstId::None;
  }

  llvm::SmallVector<SemIR::InstId> type_inst_ids;

  if (auto tuple_value =
          context.constant_values().TryGetInstAs<SemIR::TupleValue>(
              value_const_id)) {
    for (auto tuple_inst_id :
         context.inst_blocks().Get(tuple_value->elements_id)) {
      // An element that splices in the result of a template-dependent action,
      // such as `T.Elem` or `x.0`, is the splice's constant, which is not
      // attached to the current generic, so a conversion of it would not be
      // resolved in a specific. Convert the generic's instruction for that
      // constant instead.
      if (context.insts().Is<SemIR::SpliceInst>(tuple_inst_id)) {
        tuple_inst_id =
            GetOrAddInstWithSpecificConstantValue(context, tuple_inst_id);
      }
      // A segment that is a compile-time pack of types or facets, `... each T`,
      // is the type segment `...⟬each T⟭`.
      if (auto pack_type = context.types().TryGetAs<SemIR::PackType>(
              context.insts().Get(tuple_inst_id).type_id())) {
        type_inst_ids.push_back(context.types().GetTypeInstId(
            GetPackType(context, tuple_inst_id, pack_type->arity_id)));
        continue;
      }
      // TODO: This call recurses back into conversion. Switch to an
      // iterative approach.
      type_inst_ids.push_back(
          ExprAsType(context, loc_id, tuple_inst_id, target.diagnose).inst_id);
    }
  } else {
    // A value of type TupleType that isn't a TupleValue must be a symbolic
    // binding.
    CARBON_CHECK(context.constant_values().InstIs<SemIR::SymbolicBinding>(
        value_const_id));
    // Form a TupleAccess for each element in the symbolic value, which is then
    // converted to a `type` or diagnosed as an error.
    auto tuple_type = context.types().GetAs<SemIR::TupleType>(value_type_id);
    auto type_elements = context.types().GetBlockAsTypeIds(
        context.inst_blocks().Get(tuple_type.type_elements_id));
    for (auto [i, type_id] : llvm::enumerate(type_elements)) {
      auto access_inst_id =
          GetOrAddInst<SemIR::TupleAccess>(context, loc_id,
                                           {.type_id = type_id,
                                            .tuple_id = value_id,
                                            .index = SemIR::ElementIndex(i)});
      // TODO: This call recurses back into conversion. Switch to an
      // iterative approach.
      type_inst_ids.push_back(
          ExprAsType(context, loc_id, access_inst_id, target.diagnose).inst_id);
    }
  }

  // TODO: Should we add this as an instruction? It will contain
  // references to local InstIds.
  auto tuple_type_id = GetTupleType(context, type_inst_ids);
  return context.types().GetTypeInstId(tuple_type_id);
}

// Create a reference to the vtable pointer for a class. Returns None if the
// class has no vptr.
static auto CreateVtablePtrRef(Context& context, SemIR::LocId loc_id,
                               SemIR::ClassType vtable_class_type)
    -> SemIR::InstId {
  auto vtable_decl_id =
      context.classes().Get(vtable_class_type.class_id).vtable_decl_id;
  if (!vtable_decl_id.has_value()) {
    return SemIR::InstId::None;
  }

  LoadImportRef(context, vtable_decl_id);
  auto canonical_vtable_decl_id =
      context.constant_values().GetConstantInstId(vtable_decl_id);
  auto vtable_id = context.insts()
                       .GetAs<SemIR::VtableDecl>(canonical_vtable_decl_id)
                       .vtable_id;
  // A vtable laid out by C++ is lowered from the class's C++ declaration, which
  // has to be complete for that. A Carbon class imported from another library
  // can have none in this file, or one that C++ needed only for a pointer or
  // for a member of the class.
  if (!context.vtables().Get(vtable_id).carbon_native_vtable &&
      !context.classes()
           .Get(vtable_class_type.class_id)
           .generic_id.has_value()) {
    ExportAndCompleteClassToCpp(context, vtable_class_type);
  }
  return AddInst<SemIR::VtablePtr>(
      context, loc_id,
      {.type_id = GetPointerType(context, SemIR::VtableType::TypeInstId),
       .vtable_id = vtable_id,
       .specific_id = vtable_class_type.specific_id});
}

// Returns whether the given expression performs in-place initialization (or is
// invalid). The category can be passed if known, otherwise it will be computed.
static auto IsInPlaceInitializing(Context& context, SemIR::InstId result_id,
                                  SemIR::ExprCategory category) {
  return category == SemIR::ExprCategory::InPlaceInitializing ||
         (category == SemIR::ExprCategory::ReprInitializing &&
          SemIR::InitRepr::ForType(context.sem_ir(),
                                   context.insts().Get(result_id).type_id())
                  .kind == SemIR::InitRepr::InPlace) ||
         category == SemIR::ExprCategory::Error;
}
static auto IsInPlaceInitializing(Context& context, SemIR::InstId result_id) {
  auto category = SemIR::GetExprCategory(context.sem_ir(), result_id);
  return IsInPlaceInitializing(context, result_id, category);
}

// Returns the index of the vptr field in the given struct type fields, or
// None if there is no vptr field.
static auto GetVptrFieldIndex(llvm::ArrayRef<SemIR::StructTypeField> fields)
    -> SemIR::ElementIndex {
  // If the type introduces a vptr, it will always be the first field.
  bool has_vptr =
      !fields.empty() && fields.front().name_id == SemIR::NameId::Vptr;
  return has_vptr ? SemIR::ElementIndex(0) : SemIR::ElementIndex::None;
}

// Builds a member access expression naming the vptr field of the given class
// object. This is analogous to what `PerformMemberAccess` for `NameId::Vptr`
// would return if the vptr could be found by name lookup. Returns `None` if the
// class is or extends a C++ class that has its vptrs only in several base
// classes, or in a virtual one.
static auto PerformVptrAccess(Context& context, SemIR::LocId loc_id,
                              SemIR::InstId class_ref_id) -> SemIR::InstId {
  auto class_type_id = context.insts().Get(class_ref_id).type_id();
  while (class_ref_id.has_value()) {
    // The type of `ref_id` must be a class type, possibly qualified, as for a
    // `const` object.
    if (class_type_id == SemIR::ErrorInst::TypeId) {
      return SemIR::ErrorInst::InstId;
    }
    auto class_type = context.types().GetAs<SemIR::ClassType>(
        context.types().GetUnqualifiedType(class_type_id));
    auto& class_info = context.classes().Get(class_type.class_id);

    // Get the object representation.
    auto object_repr_id =
        class_info.GetObjectRepr(context.sem_ir(), class_type.specific_id);
    if (object_repr_id == SemIR::ErrorInst::TypeId) {
      return SemIR::ErrorInst::InstId;
    }

    SemIR::StructTypeFieldsId struct_type_fields_id =
        SemIR::StructTypeFieldsId::None;
    if (const auto& custom_layout_type =
            context.types().TryGetAs<SemIR::CustomLayoutType>(object_repr_id)) {
      struct_type_fields_id = custom_layout_type->fields_id;
    } else {
      struct_type_fields_id =
          context.types().GetAs<SemIR::StructType>(object_repr_id).fields_id;
    }

    // Check to see if this class introduces the vptr.
    auto repr_fields = context.struct_type_fields().Get(struct_type_fields_id);
    if (auto vptr_field_index = GetVptrFieldIndex(repr_fields);
        vptr_field_index.has_value()) {
      return AddInst<SemIR::ClassElementAccess>(
          context, loc_id,
          {.type_id = context.types().GetTypeIdForTypeInstId(
               repr_fields[vptr_field_index.index].type_inst_id),
           .base_id = class_ref_id,
           .index = vptr_field_index});
    }

    // Otherwise, step through to the base class and try again.
    if (!class_info.base_id.has_value()) {
      return SemIR::InstId::None;
    }
    auto base_decl = context.insts().GetAs<SemIR::BaseDecl>(class_info.base_id);
    class_type_id = context.types().GetTypeIdForTypeInstId(
        repr_fields[base_decl.index.index].type_inst_id);
    class_ref_id =
        AddInst<SemIR::ClassElementAccess>(context, loc_id,
                                           {.type_id = class_type_id,
                                            .base_id = class_ref_id,
                                            .index = base_decl.index});
  }
  return class_ref_id;
}

// Stores `vptr_id` in the vptr at `dest_id`, in the object that `init_id`
// initializes. Returns an initializer of type `type_id` for the object.
static auto AddVptrInit(Context& context, SemIR::LocId loc_id,
                        SemIR::TypeId type_id, SemIR::InstId init_id,
                        SemIR::InstId vptr_id, SemIR::InstId dest_id)
    -> SemIR::InstId {
  auto vptr_init_id = AddInst<SemIR::InPlaceInit>(
      context, loc_id,
      {.type_id = context.insts().Get(dest_id).type_id(),
       .src_id = vptr_id,
       .dest_id = dest_id});
  return AddInst<SemIR::UpdateInit>(context, loc_id,
                                    {.type_id = type_id,
                                     .base_init_id = init_id,
                                     .update_init_id = vptr_init_id});
}

// An adapter has no vptr of its own, but the object of the class at the end of
// the chain of adapters can have one. Returns that class if Carbon has to store
// this vptr. Otherwise, or if `type_id` is no adapter, returns `None`. The
// object in an adapter of a `partial` type stays partial, unless
// `complete_adapted` is set.
static auto GetAdaptedClassWithVptr(Context& context, SemIR::TypeId type_id,
                                    bool complete_adapted) -> SemIR::TypeId {
  auto adapted_type_id = SemIR::TypeId::None;
  while (true) {
    auto next_type_id = context.types().GetAdaptedType(type_id);
    if (!next_type_id.has_value()) {
      break;
    }
    auto [unqual_type_id, quals] =
        context.types().GetUnqualifiedTypeAndQualifiers(next_type_id);
    if ((!complete_adapted && quals.HasAnyOf(SemIR::TypeQualifiers::Partial)) ||
        quals.HasAnyOf(SemIR::TypeQualifiers::MaybeUnformed)) {
      // The adapted object stays partial, or doesn't have to exist.
      return SemIR::TypeId::None;
    }
    adapted_type_id = type_id = unqual_type_id;
  }

  if (!adapted_type_id.has_value()) {
    return SemIR::TypeId::None;
  }

  // The store must not make this file define the vtable: it would lower virtual
  // functions, and can't lower a call to a C++ function that only the syntax
  // tree of another file has.
  // TODO: Support a class that is generic or in a function.
  if (auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
      class_type &&
      !SemIR::DefiningFileOwnsVtable(
          context.sem_ir(), context.classes().Get(class_type->class_id))) {
    return SemIR::TypeId::None;
  }

  // TODO: Support a class that is or extends a C++ class. Only Clang can emit
  // its vtable, and only in a file that has the C++ declaration.
  bool has_vptr = false;
  while (type_id.has_value()) {
    auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
    if (!class_type) {
      return SemIR::TypeId::None;
    }
    const auto& class_info = context.classes().Get(class_type->class_id);
    if (context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
      return SemIR::TypeId::None;
    }
    has_vptr |= class_info.vtable_decl_id.has_value();
    type_id = class_info.GetBaseType(context.sem_ir(), class_type->specific_id);
  }
  return has_vptr ? adapted_type_id : SemIR::TypeId::None;
}

// Completes the object of type `type_id` that `init_id` initializes, if the
// type is an adapter: stores the vptr of the object that it holds.
// `complete_adapted` is as for `GetAdaptedClassWithVptr`. `get_storage` returns
// the object of the adapter. Returns `init_id` if nothing is stored.
static auto InitAdaptedVptr(
    Context& context, SemIR::LocId loc_id, SemIR::TypeId type_id,
    bool complete_adapted, SemIR::InstId init_id,
    llvm::function_ref<auto()->SemIR::InstId> get_storage) -> SemIR::InstId {
  auto adapted_type_id = GetAdaptedClassWithVptr(
      context, context.types().GetUnqualifiedType(type_id), complete_adapted);
  if (!adapted_type_id.has_value()) {
    return init_id;
  }
  auto object_id = AddInst<SemIR::AsCompatible>(
      context, loc_id,
      {.type_id = adapted_type_id, .source_id = get_storage()});
  auto vptr_id = CreateVtablePtrRef(
      context, loc_id,
      context.types().GetAs<SemIR::ClassType>(adapted_type_id));
  return AddVptrInit(context, loc_id, type_id, init_id, vptr_id,
                     PerformVptrAccess(context, loc_id, object_id));
}

// Converts an initializer for a type `partial T` to an initializer for `T` by
// initializing the vptr if necessary. When the initializer's own storage is of
// a class derived from `T`, the result is an initializer for that class, which
// the caller converts to `T`. `complete_adapted` is as for
// `GetAdaptedClassWithVptr`.
static auto ConvertPartialInitializerToNonPartial(
    Context& context, SemIR::LocId loc_id, ConversionTarget target,
    SemIR::ClassType vtable_class_type, bool complete_adapted,
    SemIR::InstId result_id) -> SemIR::InstId {
  // The vptr is stored in the object that the initializer initializes. When
  // the initializer already refers to its storage, as a call's return slot
  // that an element of an aggregate placed, that storage is used, because the
  // instructions that compute the target's storage were moved there. The
  // object is of the storage's class, which can be derived from the target's
  // class, and takes that class's vtable.
  auto storage_id = FindStorageArgForInitializer(context.sem_ir(), result_id);
  auto result_type_id = target.type_id;
  if (storage_id.has_value()) {
    auto object_type_id = context.types().GetUnqualifiedType(
        context.insts().Get(storage_id).type_id());
    if (auto object_class_type =
            context.types().TryGetAs<SemIR::ClassType>(object_type_id);
        object_class_type &&
        (object_class_type->class_id != vtable_class_type.class_id ||
         object_class_type->specific_id != vtable_class_type.specific_id)) {
      vtable_class_type = *object_class_type;
      result_type_id = object_type_id;
    }
  }

  auto vptr_id = CreateVtablePtrRef(context, loc_id, vtable_class_type);
  if (!vptr_id.has_value()) {
    // No vtable pointer in this class. If it is an adapter, the object that it
    // holds can need one.
    return InitAdaptedVptr(context, loc_id, result_type_id, complete_adapted,
                           result_id, [&] {
                             if (storage_id.has_value()) {
                               return storage_id;
                             }
                             target.storage_access_block->InsertHere();
                             return target.storage_id;
                           });
  }

  CARBON_CHECK(
      IsInPlaceInitializing(context, result_id),
      "Type with vptr should have in-place initializing representation");

  if (!storage_id.has_value()) {
    target.storage_access_block->InsertHere();
    storage_id = target.storage_id;
  }
  auto dest_id = PerformVptrAccess(context, loc_id, storage_id);
  if (!dest_id.has_value()) {
    if (context.name_scopes()
            .Get(context.classes().Get(vtable_class_type.class_id).scope_id)
            .is_cpp_scope()) {
      // The constructor of the C++ class has set each vptr.
      return result_id;
    }
    context.TODO(loc_id,
                 "initializing an object of a class that extends a C++ class "
                 "with several polymorphic base classes or a virtual one");
    return SemIR::ErrorInst::InstId;
  }
  return AddVptrInit(context, loc_id, result_type_id, result_id, vptr_id,
                     dest_id);
}

// Common implementation for ConvertStructToStruct and ConvertStructToClass.
template <typename TargetAccessInstT, typename GetDefault>
static auto ConvertStructToStructOrClass(
    Context& context, SemIR::LocId loc_id, SemIR::StructType src_type,
    SemIR::StructType dest_type, SemIR::InstId value_id,
    ConversionTarget target, GetDefault get_default,
    SemIR::ClassType* vtable_class_type = nullptr) -> SemIR::InstId {
  static_assert(std::is_same_v<SemIR::ClassElementAccess, TargetAccessInstT> ||
                std::is_same_v<SemIR::StructAccess, TargetAccessInstT>);
  constexpr bool ToClass =
      std::is_same_v<SemIR::ClassElementAccess, TargetAccessInstT>;

  auto& sem_ir = context.sem_ir();
  auto src_elem_fields = sem_ir.struct_type_fields().Get(src_type.fields_id);
  auto dest_elem_fields = sem_ir.struct_type_fields().Get(dest_type.fields_id);

  auto value_loc_id = GetInstLocationOrFallback(context, value_id, loc_id);

  // If we're initializing from a struct literal, we will use its elements
  // directly. Otherwise, materialize a temporary if needed and index into the
  // result.
  auto literal =
      GetAggregateLiteralElements<SemIR::StructLiteral>(context, value_id);
  if (!literal.has_value()) {
    value_id = MaterializeIfInitializer(context, loc_id, value_id);
  }

  // Prepare to look up fields in the source by index. Also check for
  // source fields that don't match any field in the destination.
  Map<SemIR::NameId, int32_t> src_field_indexes;
  if (src_type.fields_id != dest_type.fields_id) {
    Set<SemIR::NameId, 16> dest_field_names;
    for (auto field : dest_elem_fields) {
      dest_field_names.Insert(field.name_id);
    }

    for (auto [i, field] : llvm::enumerate(src_elem_fields)) {
      if (!dest_field_names.Lookup(field.name_id)) {
        if (target.diagnose) {
          if (literal.elems_id.has_value()) {
            CARBON_DIAGNOSTIC(StructInitUnexpectedFieldInLiteral, Error,
                              "struct {0} has no field named `{1}`",
                              SemIR::TypeId, SemIR::NameId);
            context.emitter().Emit(value_loc_id,
                                   StructInitUnexpectedFieldInLiteral,
                                   target.type_id, field.name_id);
          } else {
            CARBON_DIAGNOSTIC(StructInitUnexpectedFieldInConversion, Error,
                              "cannot convert from struct type {0} to {1}: "
                              "unexpected field `{2}` in source type",
                              TypeOfInstId, SemIR::TypeId, SemIR::NameId);
            context.emitter().Emit(value_loc_id,
                                   StructInitUnexpectedFieldInConversion,
                                   value_id, target.type_id, field.name_id);
          }
        }
        return SemIR::ErrorInst::InstId;
      }

      auto result = src_field_indexes.Insert(field.name_id, i);
      CARBON_CHECK(result.is_inserted(), "Duplicate field in source structure");
    }
  }

  if (literal.has_value()) {
    PlacePendingStorage(context, value_id, target.storage_access_block);
  }

  ConversionTarget::Kind inner_kind =
      GetAggregateElementConversionTargetKind(sem_ir, target);

  // Initialize each element of the destination from the corresponding element
  // of the source.
  // TODO: Annotate diagnostics coming from here with the element index.
  auto new_block =
      (literal.has_value() &&
       !GetVptrFieldIndex(dest_elem_fields).has_value() &&
       context.inst_blocks().Get(literal.elems_id).size() ==
           dest_elem_fields.size())
          ? SemIR::CopyOnWriteInstBlock(&sem_ir, literal.elems_id)
          : SemIR::CopyOnWriteInstBlock(
                &sem_ir, SemIR::CopyOnWriteInstBlock::UninitializedBlock{
                             dest_elem_fields.size()});
  for (auto [dest_field_index, dest_field] :
       llvm::enumerate(dest_elem_fields)) {
    if (dest_field.name_id == SemIR::NameId::Vptr) {
      if constexpr (!ToClass) {
        CARBON_FATAL("Only classes should have vptrs.");
      }
      target.storage_access_block->InsertHere();
      auto vptr_type_id =
          context.types().GetTypeIdForTypeInstId(dest_field.type_inst_id);
      auto dest_id = AddInst<SemIR::ClassElementAccess>(
          context, value_loc_id,
          {.type_id = vptr_type_id,
           .base_id = target.storage_id,
           .index = SemIR::ElementIndex(dest_field_index)});
      auto vtable_ptr_id = SemIR::InstId::None;
      if (vtable_class_type) {
        vtable_ptr_id =
            CreateVtablePtrRef(context, value_loc_id, *vtable_class_type);
        // Track that we initialized the vptr so we don't do it again.
        vtable_class_type = nullptr;
      } else {
        // For a partial class type, we leave the vtable pointer uninitialized.
        // TODO: Consider storing a specified value such as null for hardening.
        vtable_ptr_id = AddInst<SemIR::UninitializedValue>(
            context, value_loc_id,
            {.type_id =
                 GetPointerType(context, SemIR::VtableType::TypeInstId)});
      }
      auto init_id = AddInst<SemIR::InPlaceInit>(context, value_loc_id,
                                                 {.type_id = vptr_type_id,
                                                  .src_id = vtable_ptr_id,
                                                  .dest_id = dest_id});
      new_block.Set(dest_field_index, init_id);
      continue;
    }

    if (dest_field.name_id == SemIR::NameId::ChoicePayload) {
      if constexpr (!ToClass) {
        CARBON_FATAL("Only choice classes should have payload fields.");
      }
      // The payload region of a payload-carrying choice is written by the
      // alternatives' constructor functions; a payload-free alternative
      // constant covers the field with an uninitialized value, like the
      // partial-class vptr fill above. The name is not spellable, so the
      // source can never supply this field.
      target.storage_access_block->InsertHere();
      auto payload_type_id =
          context.types().GetTypeIdForTypeInstId(dest_field.type_inst_id);
      auto dest_id = AddInst<SemIR::ClassElementAccess>(
          context, value_loc_id,
          {.type_id = payload_type_id,
           .base_id = target.storage_id,
           .index = SemIR::ElementIndex(dest_field_index)});
      auto uninit_id = AddInst<SemIR::UninitializedValue>(
          context, value_loc_id, {.type_id = payload_type_id});
      auto init_id = AddInst<SemIR::InPlaceInit>(context, value_loc_id,
                                                 {.type_id = payload_type_id,
                                                  .src_id = uninit_id,
                                                  .dest_id = dest_id});
      new_block.Set(dest_field_index, init_id);
      continue;
    }

    // Find the matching source field.
    auto src_field_index = dest_field_index;
    bool found = true;
    if (src_type.fields_id != dest_type.fields_id) {
      if (auto lookup = src_field_indexes.Lookup(dest_field.name_id)) {
        src_field_index = lookup.value();
      } else {
        found = false;
      }
    }

    // When initializing the `.base` field of a class, the destination type is
    // `partial Base`, not `Base`. A struct can have a field of that name too,
    // which holds a complete object.
    // TODO: Skip this if the source field is an initializing expression of the
    // non-partial type in order to produce smaller IR.
    auto dest_field_type_inst_id = dest_field.type_inst_id;
    if (ToClass && dest_field.name_id == SemIR::NameId::Base) {
      auto partial_type_id = GetQualifiedType(
          context,
          context.types().GetTypeIdForTypeInstId(dest_field.type_inst_id),
          SemIR::TypeQualifiers::Partial);
      dest_field_type_inst_id = context.types().GetTypeInstId(partial_type_id);
    }

    SemIR::InstId init_id = SemIR::InstId::None;
    if (found) {
      auto src_field = src_elem_fields[src_field_index];

      // TODO: This call recurses back into conversion. Switch to an iterative
      // approach.
      init_id = ConvertAggregateElement<SemIR::StructAccess, TargetAccessInstT>(
          context, value_loc_id, value_id, src_field.type_inst_id, literal,
          inner_kind, target.storage_id, dest_field_type_inst_id,
          target.storage_access_block, src_field_index, dest_field_index,
          target.diagnose);
    } else {
      init_id = get_default(dest_field.name_id);
      if (init_id.has_value() && init_id != SemIR::ErrorInst::InstId &&
          target.is_initializer() && target.storage_id.has_value()) {
        // The default is the constant value of the field's initializer.
        // Initialize the field's storage from it, as the vptr is above, so that
        // the class's initializer has an initializer for each field even when
        // another field is not constant.
        auto dest_field_type_id =
            context.types().GetTypeIdForTypeInstId(dest_field_type_inst_id);
        target.storage_access_block->InsertHere();
        auto dest_id = MakeElementAccessInst<TargetAccessInstT>(
            context, value_loc_id, target.storage_id, dest_field_type_id,
            context, dest_field_index);
        init_id = AddInst<SemIR::InPlaceInit>(context, value_loc_id,
                                              {.type_id = dest_field_type_id,
                                               .src_id = init_id,
                                               .dest_id = dest_id});
      }
    }

    if (init_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }

    if (!init_id.has_value()) {
      if (target.diagnose) {
        if (literal.elems_id.has_value()) {
          CARBON_DIAGNOSTIC(
              StructInitMissingFieldInLiteral, Error,
              "missing value for field `{0}` in struct initialization",
              SemIR::NameId);
          context.emitter().Emit(value_loc_id, StructInitMissingFieldInLiteral,
                                 dest_field.name_id);
        } else {
          CARBON_DIAGNOSTIC(StructInitMissingFieldInConversion, Error,
                            "cannot convert from struct type {0} to {1}: "
                            "missing field `{2}` in source type",
                            TypeOfInstId, SemIR::TypeId, SemIR::NameId);
          context.emitter().Emit(value_loc_id,
                                 StructInitMissingFieldInConversion, value_id,
                                 target.type_id, dest_field.name_id);
        }
      }
      return SemIR::ErrorInst::InstId;
    }

    // When initializing the base, adjust the type of the initializer from
    // `partial Base` to `Base`. This isn't strictly correct, since we haven't
    // finished initializing a `Base` until we store to the vptr, but is better
    // than having an inconsistent type for the struct field initializer.
    if (dest_field_type_inst_id != dest_field.type_inst_id) {
      auto base_type_id =
          context.types().GetTypeIdForTypeInstId(dest_field.type_inst_id);
      // No derived class stores to the object of an adapter, so if the base
      // class is one, its object is complete already.
      init_id =
          InitAdaptedVptr(context, value_loc_id, base_type_id,
                          /*complete_adapted=*/false, init_id, [&] {
                            target.storage_access_block->InsertHere();
                            return MakeElementAccessInst<TargetAccessInstT>(
                                context, value_loc_id, target.storage_id,
                                base_type_id, context, dest_field_index);
                          });
      init_id = AddInst<SemIR::AsCompatible>(
          context, value_loc_id,
          {.type_id = base_type_id, .source_id = init_id});
    }

    new_block.Set(dest_field_index, init_id);
  }

  bool is_init = target.is_initializer();
  if (ToClass) {
    target.storage_access_block->InsertHere();
    CARBON_CHECK(is_init,
                 "Converting directly to a class value is not supported");
    auto result_id = AddInst<SemIR::ClassInit>(context, value_loc_id,
                                               {.type_id = target.type_id,
                                                .elements_id = new_block.id(),
                                                .dest_id = target.storage_id});
    if (vtable_class_type) {
      result_id = ConvertPartialInitializerToNonPartial(
          context, value_loc_id, target, *vtable_class_type,
          /*complete_adapted=*/false, result_id);
    }
    return result_id;
  } else if (is_init) {
    target.storage_access_block->InsertHere();
    return AddInst<SemIR::StructInit>(context, value_loc_id,
                                      {.type_id = target.type_id,
                                       .elements_id = new_block.id(),
                                       .dest_id = target.storage_id});
  } else {
    return AddInst<SemIR::StructValue>(
        context, value_loc_id,
        {.type_id = target.type_id, .elements_id = new_block.id()});
  }
}

// Performs a conversion from a struct to a struct type. This function only
// converts the type, and does not perform a final conversion to the requested
// expression category.
static auto ConvertStructToStruct(Context& context, SemIR::LocId loc_id,
                                  SemIR::StructType src_type,
                                  SemIR::StructType dest_type,
                                  SemIR::InstId value_id,
                                  ConversionTarget target) -> SemIR::InstId {
  return ConvertStructToStructOrClass<SemIR::StructAccess>(
      context, loc_id, src_type, dest_type, value_id, target,
      /*get_default=*/[](SemIR::NameId) { return SemIR::InstId::None; });
}

// Performs the designated single-field initialization of a `union` from a
// struct literal or struct value: `{.word = 5}` initializes exactly the named
// field, in place, and produces a one-element `ClassInit`
// (docs/design/unions.md, "Initialization and assignment"). The union's object
// representation is a `CustomLayoutType` with every field at offset zero, so
// there is no whole-union aggregate initialization: zero or several designated
// fields are diagnosed. The other fields are deliberately not covered: at
// offset zero a cover's store would clobber the designated value, and the
// element-count convention exists for the constant fold, which
// `EvalConstantInst` for `ClassInit` never performs for a designated union
// member. This function only converts the type, and does not perform a final
// conversion to the requested expression category.
static auto ConvertStructToUnion(Context& context, SemIR::StructType src_type,
                                 SemIR::CustomLayoutType dest_repr,
                                 SemIR::InstId value_id,
                                 ConversionTarget target) -> SemIR::InstId {
  auto& sem_ir = context.sem_ir();
  PendingBlock target_block(&context);

  // A template-dependent union value is converted for each instantiation,
  // after the designated field is checked below.
  bool defer_value =
      !target.is_initializer() &&
      IsTemplateDependentValueTemporary(context, value_id, target.type_id);

  // If we're trying to create a union value, form temporary storage to hold
  // the initializer.
  if (!target.is_initializer() && !defer_value) {
    target.kind = ConversionTarget::Kind::Initializing;
    target.storage_access_block = &target_block;
    target.storage_id = target_block.AddInst<SemIR::TemporaryStorage>(
        SemIR::LocId(value_id), {.type_id = target.type_id});
  }

  SemIR::LocId value_loc_id(value_id);
  auto src_elem_fields = sem_ir.struct_type_fields().Get(src_type.fields_id);
  if (src_elem_fields.size() != 1) {
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(UnionInitNotSingleField, Error,
                        "initializer for union {0} must designate exactly one "
                        "field; found {1}",
                        SemIR::TypeId, int);
      context.emitter().Emit(value_loc_id, UnionInitNotSingleField,
                             target.type_id,
                             static_cast<int>(src_elem_fields.size()));
    }
    return SemIR::ErrorInst::InstId;
  }
  auto src_field = src_elem_fields.front();

  auto dest_elem_fields = sem_ir.struct_type_fields().Get(dest_repr.fields_id);
  const auto* dest_field_it =
      llvm::find_if(dest_elem_fields, [&](const SemIR::StructTypeField& field) {
        return field.name_id == src_field.name_id;
      });
  if (dest_field_it == dest_elem_fields.end()) {
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(UnionInitUnknownField, Error,
                        "union {0} has no field named `{1}`", SemIR::TypeId,
                        SemIR::NameId);
      context.emitter().Emit(value_loc_id, UnionInitUnknownField,
                             target.type_id, src_field.name_id);
    }
    return SemIR::ErrorInst::InstId;
  }
  auto dest_field = *dest_field_it;
  auto dest_field_index =
      static_cast<size_t>(dest_field_it - dest_elem_fields.begin());
  if (defer_value) {
    return value_id;
  }

  // If we're initializing from a struct literal, we will use its element
  // directly. Otherwise, materialize a temporary if needed and index into the
  // result.
  auto literal =
      GetAggregateLiteralElements<SemIR::StructLiteral>(context, value_id);
  if (!literal.has_value()) {
    value_id =
        MaterializeIfInitializer(context, SemIR::LocId(value_id), value_id);
  }

  ConversionTarget::Kind inner_kind =
      GetAggregateElementConversionTargetKind(sem_ir, target);
  auto init_id =
      ConvertAggregateElement<SemIR::StructAccess, SemIR::ClassElementAccess>(
          context, value_loc_id, value_id, src_field.type_inst_id, literal,
          inner_kind, target.storage_id, dest_field.type_inst_id,
          target.storage_access_block,
          /*src_field_index=*/0, dest_field_index, target.diagnose);
  if (init_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  target.storage_access_block->InsertHere();
  return AddInst<SemIR::ClassInit>(
      context, value_loc_id,
      {.type_id = target.type_id,
       .elements_id = sem_ir.inst_blocks().Add({init_id}),
       .dest_id = target.storage_id});
}

// Returns whether the struct type `src_type` names exactly the fields of
// `dest_type` that a struct can initialize, which excludes a class's vptr and
// a choice's payload. If `is_defaulted` is given, a field of `dest_type` that
// `src_type` omits is allowed when `is_defaulted` holds for its name.
static auto HasSameFieldNames(
    Context& context, SemIR::StructType src_type, SemIR::StructType dest_type,
    llvm::function_ref<auto(SemIR::NameId)->bool> is_defaulted = nullptr)
    -> bool {
  auto src_fields = context.struct_type_fields().Get(src_type.fields_id);
  int32_t num_named_fields = 0;
  for (auto dest_field :
       context.struct_type_fields().Get(dest_type.fields_id)) {
    if (dest_field.name_id == SemIR::NameId::Vptr ||
        dest_field.name_id == SemIR::NameId::ChoicePayload) {
      continue;
    }
    if (llvm::any_of(src_fields, [&](const SemIR::StructTypeField& field) {
          return field.name_id == dest_field.name_id;
        })) {
      ++num_named_fields;
    } else if (!is_defaulted || !is_defaulted(dest_field.name_id)) {
      return false;
    }
  }
  return static_cast<int32_t>(src_fields.size()) == num_named_fields;
}

// Returns the declaration of the field named `name_id` in the class scope
// `class_scope`, if that name is a field.
static auto TryGetFieldDecl(Context& context,
                            const SemIR::NameScope& class_scope,
                            SemIR::NameId name_id)
    -> std::optional<SemIR::FieldDecl> {
  auto entry_id = class_scope.Lookup(name_id);
  if (!entry_id.has_value()) {
    return std::nullopt;
  }
  auto field_inst_id = class_scope.GetEntry(*entry_id).result.target_inst_id();
  LoadImportRef(context, field_inst_id);
  field_inst_id = context.constant_values().GetConstantInstId(field_inst_id);
  return context.insts().TryGetAs<SemIR::FieldDecl>(field_inst_id);
}

// Returns the constant value of the default initializer `initializer_id` of a
// field of a class in the class's specific `specific_id`, read from the
// specific's resolved definition. `Convert` completes the class type first,
// which resolves that definition (`TypeCompleter`), but a template action that
// converts to the class on instantiation does not: it relies on the eval
// block's completion of the class type, which is deferred when the class type
// is symbolic, as `D(M)` is when a checked generic with the parameter `M` calls
// a template that converts `{.a = 4}` to `D(N)`. So the definition is resolved
// here, as `TypeCompleter` would resolve it; a default that cannot be formed in
// the specific, such as `N + 1` for a symbolic `N`, is diagnosed there.
static auto GetFieldInitializerInSpecific(Context& context, SemIR::LocId loc_id,
                                          SemIR::SpecificId specific_id,
                                          SemIR::InstId initializer_id)
    -> SemIR::ConstantId {
  if (specific_id.has_value()) {
    ResolveSpecificDefinition(context, loc_id, specific_id);
  }
  return GetConstantValueInSpecific(context.sem_ir(), specific_id,
                                    initializer_id);
}

// Checks access for the fields of the destination class that the source struct
// type supplies. Returns false, after diagnosing if the target asks for it, if
// one of them is not accessible.
// TODO: The design currently says that all fields of the destination class must
// be accessible, including defaulted fields omitted from the source struct.
static auto CheckSuppliedFieldAccess(Context& context,
                                     SemIR::LocId value_loc_id,
                                     SemIR::StructType src_type,
                                     const SemIR::NameScope& dest_class_scope,
                                     const ConversionTarget& target) -> bool {
  auto dest_class_const_id = context.types().GetConstantId(
      context.types().GetUnqualifiedType(target.type_id));
  AccessInfo access_info = {
      .constant_id = dest_class_const_id,
      .highest_allowed_access =
          GetHighestAllowedAccess(context, dest_class_const_id),
  };
  for (auto src_field : context.struct_type_fields().Get(src_type.fields_id)) {
    auto entry_id = dest_class_scope.Lookup(src_field.name_id);
    if (!entry_id.has_value()) {
      continue;
    }
    auto result = dest_class_scope.GetEntry(*entry_id).result;
    if (!result.is_found() ||
        !IsAccessProhibited(context, access_info, result.access_kind())) {
      continue;
    }
    if (target.diagnose) {
      auto field_inst_id = result.target_inst_id();
      LoadImportRef(context, field_inst_id);
      CheckAccess(context, value_loc_id, SemIR::LocId(field_inst_id),
                  src_field.name_id, result.access_kind(),
                  /*is_parent_access=*/false, access_info);
    }
    return false;
  }
  return true;
}

// Performs a conversion from a struct to a class type. This function only
// converts the type, and does not perform a final conversion to the requested
// expression category.
static auto ConvertStructToClass(Context& context, SemIR::LocId loc_id,
                                 SemIR::StructType src_type,
                                 SemIR::ClassType dest_type,
                                 SemIR::InstId value_id,
                                 ConversionTarget target,
                                 bool is_partial = false) -> SemIR::InstId {
  CARBON_CHECK(target.kind != ConversionTarget::Kind::InPlaceInitializing ||
               target.storage_id.has_value());
  auto value_loc_id = GetInstLocationOrFallback(context, value_id, loc_id);
  PendingBlock target_block(&context);
  auto& dest_class_info = context.classes().Get(dest_type.class_id);
  if (!is_partial &&
      dest_class_info.inheritance_kind == SemIR::Class::Abstract) {
    CARBON_DIAGNOSTIC(AbstractTypeInInit, Error,
                      "initialization of abstract class {0}", SemIR::TypeId);
    context.emitter().Emit(value_loc_id, AbstractTypeInInit, target.type_id);
  }
  auto object_repr_id =
      dest_class_info.GetObjectRepr(context.sem_ir(), dest_type.specific_id);
  if (object_repr_id == SemIR::ErrorInst::TypeId) {
    return SemIR::ErrorInst::InstId;
  }
  bool use_empty_fields = false;
  if (auto custom_layout_type =
          context.types().TryGetAs<SemIR::CustomLayoutType>(object_repr_id)) {
    bool is_cpp =
        dest_class_info.scope_id.has_value() &&
        context.name_scopes().Get(dest_class_info.scope_id).is_cpp_scope();
    if (is_cpp &&
        (!dest_class_info.is_union ||
         src_type.fields_id == SemIR::StructTypeFieldsId::Empty) &&
        IsFieldlessCppAggregate(context, dest_class_info)) {
      // Keep the native layout. For a union, let the union path handle
      // any designated member.
      use_empty_fields = true;
    } else if (dest_class_info.is_union &&
               (!is_cpp || IsImportedCppAggregate(context, dest_class_info))) {
      // A union with fields initializes one designated member. As above,
      // never bypass a C++ constructor.
      if (!CheckSuppliedFieldAccess(
              context, value_loc_id, src_type,
              context.name_scopes().Get(dest_class_info.scope_id), target)) {
        return SemIR::ErrorInst::InstId;
      }
      return ConvertStructToUnion(context, src_type, *custom_layout_type,
                                  value_id, target);
    } else {
      return value_id;
    }
  }
  auto dest_struct_type =
      use_empty_fields
          ? SemIR::StructType{.type_id = SemIR::TypeType::TypeId,
                              .fields_id = SemIR::StructTypeFieldsId::Empty}
          : context.types().GetAs<SemIR::StructType>(object_repr_id);
  const auto& dest_class_scope =
      context.name_scopes().Get(dest_class_info.scope_id);
  if (!CheckSuppliedFieldAccess(context, value_loc_id, src_type,
                                dest_class_scope, target)) {
    return SemIR::ErrorInst::InstId;
  }

  // An initializer of a class whose fields hold a part that is known only in
  // each specific of the class's generic (`HoldsPerInstantiationPart`) is
  // converted for each instantiation, if its fields are exactly the class's:
  // `Convert` defers the whole initialization, as it does when the class type
  // is itself the result of a deferred call. Such a part is an array with a
  // template-dependent bound, such as a field `array(i32, N)` of a class
  // template `C(N)` initialized from `{.a = (1, 2, 3)}`, which converting here
  // would reach (`ArrayInitDependentBound`), or a produced type, such as a
  // field `T.Item` of a class template `D(T)` initialized from `{.c = 4}`,
  // whose conversion here would not be resolved in this generic's specifics.
  // Such an initializer is deferred too when it omits only fields that have a
  // default initializer, and so is one of a class whose fields hold no such
  // part when such an omitted field's default is produced, such as
  // `var k: i32 = N + 1;` in a class template `D(N)` initialized from
  // `{.a = 4}`. On instantiation the literal takes their defaults in the
  // class's concrete specific, whether it is constant or not, because the
  // action keeps a literal as its operand (eval.cpp) and `get_default` gives
  // defaults to a literal.
  auto is_defaulted = [&](SemIR::NameId name_id) {
    auto field_decl = TryGetFieldDecl(context, dest_class_scope, name_id);
    return field_decl && context.fields()
                             .Get(field_decl->field_id)
                             .initializer_id.has_value();
  };
  // Returns whether a field that the source omits has a default initializer
  // that splices in the result of a template action of the class's generic,
  // such as `N + 1` or `T.N`, or `7` converted to `T`, in a class template.
  // That action is performed in the class's specifics, not in those of
  // another generic that forms the class type, so a default taken here can
  // name a result that the forming generic's specifics never compute, as
  // `N + 1` does; the literal takes the default of the class's concrete
  // specific on instantiation instead. A default whose value in the class's
  // specific does not depend on a template parameter, as in `D(3)`, or that
  // splices in nothing, such as `N`, is taken here.
  auto omits_produced_default = [&] {
    auto src_fields = context.struct_type_fields().Get(src_type.fields_id);
    for (auto dest_field :
         context.struct_type_fields().Get(dest_struct_type.fields_id)) {
      if (llvm::any_of(src_fields, [&](const SemIR::StructTypeField& field) {
            return field.name_id == dest_field.name_id;
          })) {
        continue;
      }
      auto field_decl =
          TryGetFieldDecl(context, dest_class_scope, dest_field.name_id);
      if (!field_decl) {
        continue;
      }
      auto initializer_id =
          context.fields().Get(field_decl->field_id).initializer_id;
      if (!initializer_id.has_value()) {
        continue;
      }
      auto const_id =
          GetFieldInitializerInSpecific(context, SemIR::LocId(value_id),
                                        dest_type.specific_id, initializer_id);
      if (const_id.is_symbolic() &&
          context.constant_values().GetSymbolicConstant(const_id).dependence ==
              SemIR::ConstantDependence::Template &&
          TemplateSpliceWalk(&context).Run(initializer_id)) {
        return true;
      }
    }
    return false;
  };
  // Returns whether the source names the class's fields, but for fields with
  // a default initializer, and either the class's fields hold a part that is
  // known only in each specific or an omitted field's default is produced, so
  // that converting the source here would fail.
  auto defers_with_defaults = [&] {
    return HasSameFieldNames(context, src_type, dest_struct_type,
                             is_defaulted) &&
           (HoldsPerInstantiationPart(context, SemIR::LocId(value_id),
                                      object_repr_id) ||
            omits_produced_default());
  };
  if (target.is_initializer() && defers_with_defaults()) {
    return value_id;
  }

  // If we're trying to create a class value, form temporary storage to hold the
  // initializer. A template-dependent source whose fields are exactly the
  // class's is converted for each instantiation instead, as is one that omits
  // only fields with a default initializer of a class that holds a part known
  // only in each specific, or one whose omitted field's default is produced, as
  // for an initializer above. Any other source is converted here, so that a
  // missing or unexpected field is diagnosed where the function is defined and
  // an omitted field takes its default here.
  if (!target.is_initializer()) {
    if (IsTemplateDependentValueTemporary(context, value_id, target.type_id) &&
        (HasSameFieldNames(context, src_type, dest_struct_type) ||
         defers_with_defaults())) {
      return value_id;
    }
    target.kind = ConversionTarget::Kind::Initializing;
    target.storage_access_block = &target_block;
    target.storage_id = target_block.AddInst<SemIR::TemporaryStorage>(
        value_loc_id, {.type_id = target.type_id});
  }

  // Provide the default value for a field. Returns `InstId::None` if no
  // default is available, or `ErrorInst::InstId` if a diagnosed error
  // occurs.
  auto get_default = [&](SemIR::NameId name_id) {
    // A deferred conversion refers to the literal itself, or through a
    // `SpecificInst` when the literal depends on the specific.
    if (!GetAggregateLiteralElements<SemIR::StructLiteral>(context, value_id)
             .has_value()) {
      return SemIR::InstId::None;
    }

    // Look up the field name in the class to get the corresponding
    // `FieldDecl`, and the field's initializer, which is evaluated as a
    // constant.
    auto field_decl = TryGetFieldDecl(context, dest_class_scope, name_id);
    if (!field_decl) {
      return SemIR::InstId::None;
    }
    auto field = context.fields().Get(field_decl->field_id);
    if (!field.initializer_id.has_value()) {
      return SemIR::InstId::None;
    }
    SemIR::ConstantId const_id = SemIR::ConstantId::NotConstant;
    const_id = GetFieldInitializerInSpecific(context, SemIR::LocId(value_id),
                                             dest_type.specific_id,
                                             field.initializer_id);
    if (const_id == SemIR::ConstantId::NotConstant) {
      context.TODO(field.initializer_id, "field initializer is not constant");
      return SemIR::ErrorInst::InstId;
    }

    return context.constant_values().GetInstId(const_id);
  };

  return ConvertStructToStructOrClass<SemIR::ClassElementAccess>(
      context, loc_id, src_type, dest_struct_type, value_id, target,
      get_default, is_partial ? nullptr : &dest_type);
}

// Try to complete the type if it's a class type or contains a class type. This
// allows us to look up information about base and adapt relationships which are
// defined in the class body.
static auto TryToCompleteClassType(Context& context, SemIR::TypeId type_id,
                                   SemIR::LocId loc_id) -> bool {
  // We want to complete the type if it _is_ a class, or there's a class type
  // somewhere inside it, such as a tuple with a class.
  //
  // TODO: For now, we use a heuristic to find types that may contain a class
  // type. This matches the types that we recurse into in
  // TypeCompleter::AddNestedIncompleteTypes.
  //
  // FacetType is intentionally omitted from this list. We do not recurse into
  // facet types looking for class types in TypeCompleter.
  if (!(context.types().Is<SemIR::ArrayType>(type_id) ||
        context.types().Is<SemIR::StructType>(type_id) ||
        context.types().Is<SemIR::TupleType>(type_id) ||
        context.types().Is<SemIR::ClassType>(type_id) ||
        context.types().Is<SemIR::ConstType>(type_id) ||
        context.types().Is<SemIR::CustomLayoutType>(type_id) ||
        context.types().Is<SemIR::MaybeUnformedType>(type_id) ||
        context.types().Is<SemIR::PackType>(type_id) ||
        context.types().Is<SemIR::PartialType>(type_id))) {
    return true;
  }
  return TryToCompleteType(context, type_id, loc_id);
}

// Returns whether an inheritance path can start at `derived_id`: it is a class
// type, which is complete.
static auto CanStartInheritancePath(Context& context, SemIR::LocId loc_id,
                                    SemIR::TypeId derived_id) -> bool {
  // Don't try to complete non-class types.
  //
  // TODO: Should we give an error when the class is incomplete? If we don't,
  // and there is an inheritance path when the class is defined, we may have a
  // coherence problem.
  return context.types().Is<SemIR::ClassType>(derived_id) &&
         TryToCompleteClassType(context, derived_id, loc_id);
}

// Appends to `path` the step from class `derived_id` through its `base`
// declaration, and returns the base class type. Returns `None` if `derived_id`
// is not a class with a base.
static auto TryAppendBaseDeclStep(Context& context, SemIR::TypeId derived_id,
                                  InheritancePath& path) -> SemIR::TypeId {
  auto derived_class_type =
      context.types().TryGetAs<SemIR::ClassType>(derived_id);
  if (!derived_class_type) {
    return SemIR::TypeId::None;
  }
  auto& derived_class = context.classes().Get(derived_class_type->class_id);
  auto base_type_id = derived_class.GetBaseType(
      context.sem_ir(), derived_class_type->specific_id);
  if (!base_type_id.has_value()) {
    return SemIR::TypeId::None;
  }
  auto base_decl =
      context.insts().GetAs<SemIR::BaseDecl>(derived_class.base_id);
  path.push_back({.derived_type_id = derived_id,
                  .index = base_decl.index,
                  .base_type_id = base_type_id});
  return base_type_id;
}

// Computes the inheritance path from class `derived_id` to class `base_id`,
// following only `base` declarations. Returns nullopt if there is none.
static auto TryComputeBaseDeclPath(Context& context, SemIR::LocId loc_id,
                                   SemIR::TypeId derived_id,
                                   SemIR::TypeId base_id)
    -> std::optional<InheritancePath> {
  // We intend for NRVO to be applied to `result`. All `return` statements in
  // this function should `return result;`.
  std::optional<InheritancePath> result(std::in_place);
  if (!CanStartInheritancePath(context, loc_id, derived_id)) {
    result = std::nullopt;
    return result;
  }
  while (derived_id != base_id) {
    derived_id = TryAppendBaseDeclStep(context, derived_id, *result);
    if (!derived_id.has_value()) {
      result = std::nullopt;
      break;
    }
  }
  return result;
}

// Computes the inheritance path from class `derived_id` to class `base_id`.
// Returns nullopt if `derived_id` is not a class derived from `base_id`. Steps
// from a Carbon class follow its `base` declaration. When `base_id` and the
// current class are both imported from C++, the steps follow the path that C++
// finds, up to `base_id` or to a Carbon class exported to C++ on that path, so
// a C++ class converts to a base that is not ambiguous; a path with a virtual
// step must be public and is one step (`TryAppendCppBasePath`).
static auto ComputeInheritancePath(Context& context, SemIR::LocId loc_id,
                                   SemIR::TypeId derived_id,
                                   SemIR::TypeId base_id)
    -> std::optional<InheritancePath> {
  // We intend for NRVO to be applied to `result`. All `return` statements in
  // this function should `return result;`.
  std::optional<InheritancePath> result(std::in_place);
  if (!CanStartInheritancePath(context, loc_id, derived_id)) {
    result = std::nullopt;
    return result;
  }
  bool base_is_cpp = IsImportedCppRecord(context, base_id);
  while (derived_id != base_id) {
    if (base_is_cpp && IsImportedCppRecord(context, derived_id)) {
      derived_id =
          TryAppendCppBasePath(context, loc_id, derived_id, base_id, *result);
    } else {
      derived_id = TryAppendBaseDeclStep(context, derived_id, *result);
    }
    if (!derived_id.has_value()) {
      result = std::nullopt;
      break;
    }
  }
  return result;
}

static auto TryMakeValueAsRef(Context& context, SemIR::LocId loc_id,
                              SemIR::InstId expr_id) -> SemIR::InstId;

// Converts `value_id`, a value or reference of the C++ class `derived_type_id`,
// or of an adapter of it, with qualifiers `quals`, to its base `base_type_id`,
// by calling the C++ function that converts a pointer, so that Clang computes
// the address of the base subobject. For a virtual base, that address depends
// on the complete object.
static auto ConvertCppUpcast(Context& context, SemIR::LocId loc_id,
                             SemIR::InstId value_id,
                             SemIR::TypeId derived_type_id,
                             SemIR::TypeId base_type_id,
                             SemIR::TypeQualifiers quals) -> SemIR::InstId {
  auto function_id = GetOrBuildCppUpcastFunction(context, loc_id,
                                                 derived_type_id, base_type_id);
  if (function_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  // The function's result is a durable reference, so convert anything less
  // durable through a value, and return a value: a field of a temporary must
  // not become assignable or addressable.
  bool is_value = SemIR::GetExprCategory(context.sem_ir(), value_id) !=
                  SemIR::ExprCategory::DurableRef;
  if (is_value) {
    value_id = ConvertToValueExpr(context, value_id);
    // A class with a virtual base has a vtable pointer, so it is not trivially
    // copyable and its value representation is a pointer.
    value_id = TryMakeValueAsRef(context, loc_id, value_id);
    CARBON_CHECK(value_id.has_value(),
                 "C++ class without a pointer value representation");
  }

  // Form `&value`, as a pointer to `derived_type_id` without the qualifiers or
  // an adapter, and call the function.
  auto value_type_id = context.insts().Get(value_id).type_id();
  auto ptr_type_id =
      GetPointerType(context, context.types().GetTypeInstId(value_type_id));
  auto ptr_id = AddInst<SemIR::AddrOf>(
      context, loc_id, {.type_id = ptr_type_id, .lvalue_id = value_id});
  auto derived_ptr_type_id =
      GetPointerType(context, context.types().GetTypeInstId(derived_type_id));
  if (ptr_type_id != derived_ptr_type_id) {
    ptr_id = AddInst<SemIR::AsCompatible>(
        context, loc_id, {.type_id = derived_ptr_type_id, .source_id = ptr_id});
  }
  auto result_id = ConvertToValueExpr(
      context, PerformCall(context, loc_id, function_id, {ptr_id},
                           /*is_desugared=*/true));
  if (result_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  // Form `*result`, with the qualifiers restored.
  auto qualified_base_type_id = GetQualifiedType(context, base_type_id, quals);
  if (quals != SemIR::TypeQualifiers::None) {
    result_id = AddInst<SemIR::AsCompatible>(
        context, loc_id,
        {.type_id = GetPointerType(
             context, context.types().GetTypeInstId(qualified_base_type_id)),
         .source_id = result_id});
  }
  auto ref_id = AddInst<SemIR::Deref>(
      context, loc_id,
      {.type_id = qualified_base_type_id, .pointer_id = result_id});
  return is_value ? ConvertToValueExpr(context, ref_id) : ref_id;
}

// Performs a conversion from a derived class value or reference to a base class
// value or reference.
static auto ConvertDerivedToBase(Context& context, SemIR::LocId loc_id,
                                 SemIR::InstId value_id,
                                 const InheritancePath& path) -> SemIR::InstId {
  // Materialize a temporary if necessary.
  value_id = ConvertToValueOrRefExpr(context, value_id);

  // Preserve type qualifiers.
  auto quals = context.types()
                   .GetUnqualifiedTypeAndQualifiers(
                       context.insts().Get(value_id).type_id())
                   .second;

  // Add a series of `.base` accesses.
  for (const auto& edge : path) {
    auto [derived_type_id, index, base_type_id] = edge;
    if (edge.converts_through_cpp_function()) {
      value_id = ConvertCppUpcast(context, loc_id, value_id, derived_type_id,
                                  base_type_id, quals);
      continue;
    }
    value_id = AddInst<SemIR::ClassElementAccess>(
        context, loc_id,
        {.type_id = GetQualifiedType(context, base_type_id, quals),
         .base_id = value_id,
         .index = index});
  }
  return value_id;
}

// Performs a conversion from a derived class pointer to a base class pointer.
static auto ConvertDerivedPointerToBasePointer(
    Context& context, SemIR::LocId loc_id, SemIR::PointerType src_ptr_type,
    SemIR::TypeId dest_ptr_type_id, SemIR::InstId ptr_id,
    const InheritancePath& path) -> SemIR::InstId {
  auto pointee_type_id =
      context.types().GetTypeIdForTypeInstId(src_ptr_type.pointee_id);

  // Form `*p`.
  ptr_id = ConvertToValueExpr(context, ptr_id);
  auto ref_id = AddInst<SemIR::Deref>(
      context, loc_id, {.type_id = pointee_type_id, .pointer_id = ptr_id});

  // Convert as a reference expression.
  ref_id = ConvertDerivedToBase(context, loc_id, ref_id, path);

  // Take the address.
  return AddInst<SemIR::AddrOf>(
      context, loc_id, {.type_id = dest_ptr_type_id, .lvalue_id = ref_id});
}

// Returns whether `category` is a valid expression category to produce as a
// result of a conversion with kind `target_kind`.
static auto IsValidExprCategoryForConversionTarget(
    SemIR::ExprCategory category, ConversionTarget::Kind target_kind) -> bool {
  switch (target_kind) {
    case ConversionTarget::Kind::Value:
      return category == SemIR::ExprCategory::Value;
    case ConversionTarget::Kind::ValueOrRef:
      return category == SemIR::ExprCategory::Value ||
             category == SemIR::ExprCategory::DurableRef ||
             category == SemIR::ExprCategory::EphemeralRef;
    case ConversionTarget::Kind::Discarded:
      return category == SemIR::ExprCategory::Value ||
             category == SemIR::ExprCategory::DurableRef ||
             category == SemIR::ExprCategory::EphemeralRef ||
             category == SemIR::ExprCategory::ReprInitializing ||
             category == SemIR::ExprCategory::InPlaceInitializing;
    case ConversionTarget::Kind::UnmarkedRefParam:
      return category == SemIR::ExprCategory::DurableRef ||
             category == SemIR::ExprCategory::EphemeralRef;
    case ConversionTarget::Kind::DurableRef:
    case ConversionTarget::Kind::RefParam:
      return category == SemIR::ExprCategory::DurableRef;
    case ConversionTarget::Kind::CppThunkRef:
      return category == SemIR::ExprCategory::EphemeralRef;
    case ConversionTarget::Kind::NoOp:
    case ConversionTarget::Kind::ExplicitAs:
    case ConversionTarget::Kind::ExplicitUnsafeAs:
      return true;
    case ConversionTarget::Kind::InPlaceInitializing:
      return category == SemIR::ExprCategory::InPlaceInitializing;
    case ConversionTarget::Kind::Initializing:
      return category == SemIR::ExprCategory::ReprInitializing;
  }
}

// Determines whether the initialization representation of the type is a copy of
// the value representation.
static auto InitReprIsCopyOfValueRepr(const SemIR::File& sem_ir,
                                      SemIR::TypeId type_id) -> bool {
  // The initializing representation is a copy of the value representation if
  // they're both copies of the object representation.
  return SemIR::InitRepr::ForType(sem_ir, type_id).IsCopyOfObjectRepr() &&
         SemIR::ValueRepr::ForType(sem_ir, type_id)
             .IsCopyOfObjectRepr(sem_ir, type_id);
}

// Determines whether we can pull a value directly out of an initializing
// expression of type `type_id` to initialize a target of type `type_id` and
// kind `target_kind`.
static auto CanUseValueOfInitializer(const SemIR::File& sem_ir,
                                     SemIR::TypeId type_id,
                                     ConversionTarget::Kind target_kind)
    -> bool {
  if (!IsValidExprCategoryForConversionTarget(SemIR::ExprCategory::Value,
                                              target_kind)) {
    // We don't want a value expression.
    return false;
  }

  // We can pull a value out of an initializing expression if it holds one.
  return InitReprIsCopyOfValueRepr(sem_ir, type_id);
}

// Determine whether the given set of qualifiers can be added by a conversion
// of an expression of the given category.
static auto CanAddQualifiers(SemIR::TypeQualifiers quals,
                             SemIR::ExprCategory cat) -> bool {
  if (quals.HasAnyOf(SemIR::TypeQualifiers::MaybeUnformed) &&
      !SemIR::IsRefCategory(cat)) {
    // `MaybeUnformed(T)` may have a different value representation or
    // initializing representation from `T`, so only allow it to be added for a
    // reference expression.
    // TODO: We should allow converting an initializing expression of type `T`
    // to `MaybeUnformed(T)`. `PerformBuiltinConversion` will need to generate
    // an `InPlaceInit` instruction when needed.
    // NOLINTNEXTLINE(readability-simplify-boolean-expr)
    return false;
  }

  // `const` and `partial` can always be added.
  return true;
}

// Determine whether the given set of qualifiers can be removed by a conversion
// of an expression of the given category.
static auto CanRemoveQualifiers(SemIR::TypeQualifiers quals,
                                SemIR::ExprCategory cat,
                                ConversionTarget::Kind kind) -> bool {
  bool allow_unsafe = kind == ConversionTarget::Kind::ExplicitUnsafeAs;

  if (quals.HasAnyOf(SemIR::TypeQualifiers::Const) && !allow_unsafe &&
      SemIR::IsRefCategory(cat) &&
      IsValidExprCategoryForConversionTarget(cat, kind)) {
    // Removing `const` is an unsafe conversion for a reference expression. But
    // it's OK if we will be converting to a different category as part of this
    // overall conversion anyway.
    return false;
  }

  if (quals.HasAnyOf(SemIR::TypeQualifiers::Partial) && !allow_unsafe &&
      !SemIR::IsInitializerCategory(cat)) {
    // Removing `partial` is an unsafe conversion for a non-initializing
    // expression. But it's OK for an initializing expression because we will
    // initialize the vptr as part of the conversion.
    return false;
  }

  if (quals.HasAnyOf(SemIR::TypeQualifiers::MaybeUnformed) &&
      (!allow_unsafe || SemIR::IsInitializerCategory(cat))) {
    // As an unsafe conversion, `MaybeUnformed` can be removed from a value or
    // reference expression.
    return false;
  }

  return true;
}

// Returns whether an object of type `type_id` is one of a type `partial T`, or
// an adapter holds one, where only a specific tells what kind of type `T` is.
static auto IsPartialOfUnknownKind(Context& context, SemIR::TypeId type_id)
    -> bool {
  while (type_id.has_value()) {
    auto [unqual_type_id, quals] =
        context.types().GetUnqualifiedTypeAndQualifiers(type_id);
    if (quals.HasAnyOf(SemIR::TypeQualifiers::Partial) &&
        IsTypeOfUnknownKind(context, unqual_type_id)) {
      return true;
    }
    type_id = context.types().GetAdaptedType(unqual_type_id);
  }
  return false;
}

// Diagnoses a failed conversion of `expr_id` to the facet type
// `target_type_id`. `query_self_const_id` is the self that impl lookup was
// queried with. The error carries notes explaining the first unsatisfied
// structural requirement of a `template constraint`, if that is why lookup
// failed (docs/design/generics/template_constraints.md, "Diagnostics: no
// SFINAE").
static auto DiagnoseConversionFailureToConstraintValue(
    Context& context, SemIR::LocId loc_id, SemIR::InstId expr_id,
    SemIR::ConstantId query_self_const_id, SemIR::TypeId target_type_id)
    -> void {
  CARBON_CHECK(context.types().Is<SemIR::FacetType>(target_type_id));

  // If the source is a facet with constraints (possibly converted to `type`),
  // then we can include those constraints in the diagnostic.
  auto const_expr_id = GetCanonicalFacet(context.sem_ir(), expr_id);
  auto const_expr_type_id = context.insts().Get(const_expr_id).type_id();

  if (context.types().IsConstrainedFacetType(const_expr_type_id)) {
    CARBON_DIAGNOSTIC(ConversionFailureFacetToFacet, Error,
                      "cannot convert type {0} that implements {1} into type "
                      "implementing {2}",
                      InstIdAsType, SemIR::TypeId, SemIR::TypeId);
    auto builder =
        context.emitter().Build(loc_id, ConversionFailureFacetToFacet, expr_id,
                                const_expr_type_id, target_type_id);
    NoteStructuralConformanceFailure(context, loc_id, query_self_const_id,
                                     target_type_id, builder);
    builder.Emit();
  } else {
    CARBON_DIAGNOSTIC(ConversionFailureTypeToFacet, Error,
                      "cannot convert type {0} into type implementing {1}",
                      InstIdAsType, SemIR::TypeId);
    auto builder = context.emitter().Build(loc_id, ConversionFailureTypeToFacet,
                                           expr_id, target_type_id);
    NoteStructuralConformanceFailure(context, loc_id, query_self_const_id,
                                     target_type_id, builder);
    builder.Emit();
  }
}

static auto PerformCopy(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId expr_id, const ConversionTarget& target)
    -> SemIR::InstId;

static auto PerformBuiltinConversion(Context& context, SemIR::LocId loc_id,
                                     SemIR::InstId value_id,
                                     ConversionTarget target) -> SemIR::InstId {
  auto& sem_ir = context.sem_ir();
  auto value = sem_ir.insts().Get(value_id);
  auto value_type_id = value.type_id();
  auto target_type_inst = sem_ir.types().GetAsInst(target.type_id);

  // Various forms of implicit conversion are supported as builtin conversions,
  // either in addition to or instead of `impl`s of `ImplicitAs` in the Carbon
  // prelude. There are a few reasons we need to perform some of these
  // conversions as builtins:
  //
  // 1) Conversions from struct and tuple *literals* have special rules that
  //    cannot be implemented by invoking `ImplicitAs`. Specifically, we must
  //    recurse into the elements of the literal before performing
  //    initialization in order to avoid unnecessary conversions between
  //    expression categories that would be performed by `ImplicitAs.Convert`.
  // 2) (Not implemented yet) Conversion of a facet to a facet type depends on
  //    the value of the facet, not only its type, and therefore cannot be
  //    modeled by `ImplicitAs`.
  // 3) Some of these conversions are used while checking the library
  //    definition of `ImplicitAs` itself or implementations of it.
  //
  // We also expect to see better performance by avoiding an `impl` lookup for
  // common conversions.
  //
  // TODO: We should provide a debugging flag to turn off as many of these
  // builtin conversions as we can so that we can test that they do the same
  // thing as the library implementations.
  //
  // The builtin conversions that correspond to `impl`s in the library all
  // correspond to `final impl`s, so we don't need to worry about `ImplicitAs`
  // being specialized in any of these cases.

  // If the value is already of the right kind and expression category, there's
  // nothing to do. Performing a conversion would decompose and rebuild tuples
  // and structs, so it's important that we bail out early in this case.
  if (value_type_id == target.type_id) {
    auto value_cat = SemIR::GetExprCategory(sem_ir, value_id);
    if (IsValidExprCategoryForConversionTarget(value_cat, target.kind)) {
      return value_id;
    }

    // If the source is an initializing expression, we may be able to pull a
    // value right out of it.
    if (value_cat == SemIR::ExprCategory::ReprInitializing &&
        CanUseValueOfInitializer(sem_ir, value_type_id, target.kind)) {
      return AddInst<SemIR::ValueOfInitializer>(
          context, loc_id, {.type_id = value_type_id, .init_id = value_id});
    }

    // Materialization is handled as part of the enclosing conversion.
    if (SemIR::IsInitializerCategory(value_cat) &&
        target.kind == ConversionTarget::Kind::ValueOrRef) {
      return value_id;
    }

    // Final destination store is handled as part of the enclosing conversion.
    if (value_cat == SemIR::ExprCategory::ReprInitializing &&
        target.kind == ConversionTarget::Kind::InPlaceInitializing) {
      return value_id;
    }

    // PerformBuiltinConversion converts each part of a tuple or struct, even
    // when the types are the same. This is not done for classes since they have
    // to define their conversions as part of their api.
    //
    // If a class adapts a tuple or struct, we convert each of its parts when
    // there's no other conversion going on (the source and target types are the
    // same). To do so, we have to insert a conversion of the value up to the
    // foundation and back down, and a conversion of the initializing object if
    // there is one.
    //
    // Implementation note: We do the conversion through a call to
    // PerformBuiltinConversion() call rather than a Convert() call to avoid
    // extraneous `converted` semir instructions on the adapted types, and as a
    // shortcut to doing the explicit calls to walk the parts of the
    // tuple/struct which happens inside PerformBuiltinConversion().
    //
    // In a template, the category can depend on a parameter, as for `n as C`
    // that calls the `impl` of a class. Then the specific does this, because
    // the parts are found in another way for each category.
    if (auto foundation_type_id =
            context.types().GetTransitiveAdaptedType(value_type_id);
        value_cat != SemIR::ExprCategory::Dependent &&
        foundation_type_id != value_type_id &&
        context.types().IsOneOf<SemIR::StructType, SemIR::TupleType>(
            foundation_type_id)) {
      auto foundation_value_id = AddInst<SemIR::AsCompatible>(
          context, loc_id,
          {.type_id = foundation_type_id, .source_id = value_id});

      auto foundation_init_id = target.storage_id;
      if (foundation_init_id != SemIR::InstId::None) {
        foundation_init_id =
            target.storage_access_block->AddInst<SemIR::AsCompatible>(
                loc_id, {.type_id = foundation_type_id,
                         .source_id = target.storage_id});
      }

      {
        // While the types are the same, the conversion can still fail if it
        // performs a copy while converting the value to another category, and
        // the type (or some part of it) is not copyable.
        Diagnostics::ContextScope diagnostic_context(
            &context.emitter(), [&](auto& builder) {
              CARBON_DIAGNOSTIC_LABEL(InCopy, "in copy of {0}", TypeOfInstId);
              builder.Attach(value_id, InCopy, value_id);
            });

        foundation_value_id = PerformBuiltinConversion(
            context, loc_id, foundation_value_id,
            {.kind = target.kind,
             .type_id = foundation_type_id,
             .storage_id = foundation_init_id,
             .storage_access_block = target.storage_access_block,
             .diagnose = target.diagnose});
        if (foundation_value_id == SemIR::ErrorInst::InstId) {
          return SemIR::ErrorInst::InstId;
        }
      }

      return AddInst<SemIR::AsCompatible>(
          context, loc_id,
          {.type_id = target.type_id, .source_id = foundation_value_id});
    }
  }

  // T implicitly converts to U if T and U are the same ignoring qualifiers, and
  // we're allowed to remove / add any qualifiers that differ. Similarly, T
  // explicitly converts to U if T is compatible with U, and we're allowed to
  // remove / add any qualifiers that differ.
  if (target.type_id != value_type_id) {
    // Convert a temporary that a reference can bind to as a reference.
    if (target.kind == ConversionTarget::Kind::UnmarkedRefParam &&
        SemIR::IsInitializerCategory(
            SemIR::GetExprCategory(sem_ir, value_id))) {
      value_id = MaterializeTemporary(context, loc_id, value_id);
    }

    auto [target_foundation_id, target_quals] =
        target.is_explicit_as()
            ? context.types().GetTransitiveUnqualifiedAdaptedType(
                  target.type_id)
            : context.types().GetUnqualifiedTypeAndQualifiers(target.type_id);
    auto [value_foundation_id, value_quals] =
        target.is_explicit_as()
            ? context.types().GetTransitiveUnqualifiedAdaptedType(value_type_id)
            : context.types().GetUnqualifiedTypeAndQualifiers(value_type_id);
    auto inheritance_path = ComputeInheritancePath(
        context, loc_id, value_foundation_id, target_foundation_id);
    if (inheritance_path && inheritance_path->empty()) {
      inheritance_path = std::nullopt;
    }
    if (target_foundation_id == value_foundation_id || inheritance_path) {
      auto category = SemIR::GetExprCategory(context.sem_ir(), value_id);
      auto added_quals = target_quals & ~value_quals;
      auto removed_quals = value_quals & ~target_quals;
      // An object of type `partial T` stays one if only a specific tells
      // whether `T` has a vptr.
      // TODO: Store the vptr in each specific.
      bool cannot_complete = SemIR::IsInitializerCategory(category) &&
                             IsPartialOfUnknownKind(context, value_type_id) &&
                             !IsPartialOfUnknownKind(context, target.type_id);
      if (!cannot_complete && CanAddQualifiers(added_quals, category) &&
          CanRemoveQualifiers(removed_quals, category, target.kind)) {
        // A struct or tuple literal still initializes each element directly
        // when the destination adds const. Converting it to a value first
        // would copy freshly initialized elements.
        if (category == SemIR::ExprCategory::Mixed) {
          ConversionTarget literal_target = {
              .kind = ConversionTarget::Kind::Value,
              .type_id = value_type_id,
              .diagnose = target.diagnose};
          if (target.is_initializer() &&
              added_quals == SemIR::TypeQualifiers::Const) {
            // T and const T have the same representation. Initialize T in
            // the target storage, then qualify the initializer below.
            literal_target = target;
            literal_target.type_id = value_type_id;
            if (target.storage_id.has_value()) {
              literal_target.storage_id =
                  target.storage_access_block->AddInst<SemIR::AsCompatible>(
                      loc_id, {.type_id = value_type_id,
                               .source_id = target.storage_id});
            }
          }
          value_id = PerformBuiltinConversion(context, loc_id, value_id,
                                              literal_target);
          if (value_id == SemIR::ErrorInst::InstId) {
            return value_id;
          }
        }

        // `MaybeUnformed(T)` might have a pointer value representation when `T`
        // does not, so convert as needed when removing `MaybeUnformed`.
        bool need_value_binding = false;
        if ((removed_quals & SemIR::TypeQualifiers::MaybeUnformed) !=
                SemIR::TypeQualifiers::None &&
            category == SemIR::ExprCategory::Value) {
          // The `MaybeUnformed(T)` operand's representation is the one that can
          // be a pointer when the two differ, so the CHECK below tests it.
          auto unformed_value_rep =
              SemIR::ValueRepr::ForType(context.sem_ir(), value_type_id);
          auto value_rep =
              SemIR::ValueRepr::ForType(context.sem_ir(), target.type_id);
          if (value_rep.kind != unformed_value_rep.kind) {
            CARBON_CHECK(unformed_value_rep.kind == SemIR::ValueRepr::Pointer);
            value_id = AddInst<SemIR::ValueAsRef>(
                context, loc_id,
                {.type_id = value_type_id, .value_id = value_id});
            need_value_binding = true;
          }
        }

        if ((removed_quals & SemIR::TypeQualifiers::Partial) !=
                SemIR::TypeQualifiers::None &&
            SemIR::IsInitializerCategory(category)) {
          auto unqual_target_type_id =
              context.types().GetUnqualifiedType(target.type_id);
          if (auto target_class_type =
                  context.types().TryGetAs<SemIR::ClassType>(
                      unqual_target_type_id)) {
            // A value or reference from an initializer of `partial T`, as when
            // `T.Make()` is passed as a value argument, initializes the vptr
            // in the initializer's own storage, which is materialized as a
            // temporary below. The object is a `T`, so it takes `T`'s vtable
            // even when the value is of a base class of `T`.
            auto partial_target = target;
            auto vtable_class_type = *target_class_type;
            PendingBlock storage_block(&context);
            // An initializer with no storage is normally not in place, so its
            // class has no vptr, and the conversion below does nothing.
            if (auto storage_id =
                    FindStorageArgForInitializer(context.sem_ir(), value_id);
                !target.is_initializer() && storage_id.has_value()) {
              partial_target.kind = ConversionTarget::Kind::InPlaceInitializing;
              partial_target.type_id =
                  context.types().GetUnqualifiedType(value_type_id);
              partial_target.storage_id = storage_id;
              partial_target.storage_access_block = &storage_block;
              vtable_class_type = context.types().GetAs<SemIR::ClassType>(
                  partial_target.type_id);
            }
            // The object can be in the storage of an adapter of a `partial`
            // type. It is completed unless the target holds a `partial` object.
            bool complete_adapted =
                !context.types()
                     .GetTransitiveUnqualifiedAdaptedType(target.type_id)
                     .second.HasAnyOf(SemIR::TypeQualifiers::Partial);
            value_id = ConvertPartialInitializerToNonPartial(
                context, GetInstLocationOrFallback(context, value_id, loc_id),
                partial_target, vtable_class_type, complete_adapted, value_id);
          }
        }

        // An expression of type T converts to U if T is a class derived from U.
        // First navigate to the base subobject. This preserves qualifiers.
        if (inheritance_path) {
          value_id = ConvertDerivedToBase(context, loc_id, value_id,
                                          *inheritance_path);
        }

        // Next, switch out the qualifiers for those of the target.
        if (context.insts().Get(value_id).type_id() != target.type_id) {
          value_id = AddInst<SemIR::AsCompatible>(
              context, loc_id,
              {.type_id = target.type_id, .source_id = value_id});
        }

        // Finally, add a value acquisition to get back to a value expression if
        // we temporarily converted to a reference earlier.
        if (need_value_binding) {
          value_id = AddInst<SemIR::AcquireValue>(
              context, loc_id,
              {.type_id = target.type_id, .value_id = value_id});
        }

        return value_id;
      } else {
        // TODO: Produce a custom diagnostic explaining that we can't perform
        // this conversion due to the change in qualifiers and/or the expression
        // category.
      }
    }
  }

  // Initializing from a struct or tuple value of the same type copies it. When
  // an `impl` of `Core.Copy` that the program declares for the type copies it,
  // that `impl` is more specific than the field-wise copy below, so it is used
  // (docs/design/generics/details.md, "Lookup resolution and specialization").
  // For a symbolic type, the `impl` is chosen for each specific, so the copy
  // calls `Core.Copy.Op`, which is the field-wise copy in a specific that no
  // such `impl` matches. A struct or tuple literal makes a new value and copies
  // nothing.
  if (value_type_id == target.type_id && target.is_initializer() &&
      !sem_ir.insts().IsOneOf<SemIR::StructLiteral, SemIR::TupleLiteral>(
          value_id)) {
    auto category = SemIR::GetExprCategory(sem_ir, value_id);
    bool is_copy = category == SemIR::ExprCategory::Value ||
                   category == SemIR::ExprCategory::DurableRef ||
                   category == SemIR::ExprCategory::EphemeralRef;
    // For a template-dependent type, the `impl` that copies it is known only
    // in each instantiation, so the copy is left to the deferred action that
    // `Convert` adds for the target's storage.
    if (is_copy && target.storage_id.has_value() &&
        context.types().IsOneOf<SemIR::StructType, SemIR::TupleType>(
            value_type_id) &&
        context.constant_values().GetDependence(context.types().GetConstantId(
            value_type_id)) == SemIR::ConstantDependence::Template) {
      return value_id;
    }
    if (is_copy && IsAggregateCopiedByCopyOp(context, loc_id, value_type_id)) {
      auto copy_id = PerformCopy(context, loc_id, value_id, target);
      // An ill-formed `Op` was diagnosed at the `impl`.
      if (sem_ir.insts().Get(copy_id).type_id() != target.type_id) {
        return SemIR::ErrorInst::InstId;
      }
      return copy_id;
    }
  }

  // A tuple (T1, T2, ..., Tn) converts to (U1, U2, ..., Un) if each Ti
  // converts to Ui.
  if (auto target_tuple_type = target_type_inst.TryAs<SemIR::TupleType>()) {
    if (auto src_tuple_type =
            sem_ir.types().TryGetAs<SemIR::TupleType>(value_type_id)) {
      return ConvertTupleToTuple(context, loc_id, *src_tuple_type,
                                 *target_tuple_type, value_id, target);
    }
  }

  // A struct {.f_1: T_1, .f_2: T_2, ..., .f_n: T_n} converts to
  // {.f_p(1): U_p(1), .f_p(2): U_p(2), ..., .f_p(n): U_p(n)} if
  // (p(1), ..., p(n)) is a permutation of (1, ..., n) and each Ti converts
  // to Ui.
  if (auto target_struct_type = target_type_inst.TryAs<SemIR::StructType>()) {
    if (auto src_struct_type =
            sem_ir.types().TryGetAs<SemIR::StructType>(value_type_id)) {
      return ConvertStructToStruct(context, loc_id, *src_struct_type,
                                   *target_struct_type, value_id, target);
    }
  }

  // No other conversions apply when the source and destination types are the
  // same.
  if (value_type_id == target.type_id) {
    return value_id;
  }

  // A tuple (T1, T2, ..., Tn) converts to array(T, n) if each Ti converts to T.
  // This applies both to `Core.Array(T, n)`, which is the type named by
  // `array(T, n)`, and to the primitive array type that it adapts.
  if (auto src_tuple_type =
          sem_ir.types().TryGetAs<SemIR::TupleType>(value_type_id)) {
    if (auto target_array_type =
            TryGetAsArrayType(context, loc_id, target.type_id)) {
      return ConvertTupleToArray(context, loc_id, *src_tuple_type,
                                 *target_array_type, value_id, target);
    }
  }

  // A call's pack literal of types (T1, T2, ..., Tn) converts to the pack
  // «T; n» if each Ti converts to T, and a pack «U; N» converts to «T; N» if U
  // converts to T.
  if (auto target_pack_type = target_type_inst.TryAs<SemIR::PackType>()) {
    if (auto literal = value.TryAs<SemIR::PackLiteral>()) {
      return ConvertPackLiteralToPack(context, *literal, *target_pack_type,
                                      value_id, target);
    }
    // A pack value of known arity, such as a compile-time pack of types deduced
    // for `T` in `[... each T: I]`, converts element by element, so that a pack
    // of constants converts to a pack of constants.
    if (auto pack_value = value.TryAs<SemIR::PackValue>();
        pack_value && sem_ir.GetZExtIntValue(target_pack_type->arity_id)) {
      auto elements = sem_ir.inst_blocks().Get(pack_value->elements_id);
      llvm::SmallVector<SemIR::InstId> converted_ids;
      converted_ids.reserve(elements.size());
      for (auto [index, element_id] : llvm::enumerate(elements)) {
        auto converted_id = Convert(
            context, loc_id, element_id,
            {.kind = ConversionTarget::Kind::Value,
             .type_id = GetPackElementTypeId(context, *target_pack_type, index),
             .diagnose = target.diagnose});
        if (converted_id == SemIR::ErrorInst::InstId) {
          return SemIR::ErrorInst::InstId;
        }
        converted_ids.push_back(converted_id);
      }
      return AddInst<SemIR::PackValue>(
          context, loc_id,
          {.type_id = target.type_id,
           .elements_id = context.inst_blocks().Add(converted_ids)});
    }
    if (auto src_pack_type =
            sem_ir.types().TryGetAs<SemIR::PackType>(value_type_id)) {
      return ConvertPackToPack(context, loc_id, *src_pack_type,
                               *target_pack_type, value_id, target);
    }
  }

  // Function types can convert to C++ function pointer types.
  if (auto fn_ptr_type =
          context.types().TryGetAs<SemIR::CppFunctionPointerType>(
              target.type_id)) {
    if (auto src_fn_type =
            context.types().TryGetAs<SemIR::FunctionType>(value_type_id)) {
      return ConvertFunctionToCppPointer(context, loc_id, *src_fn_type,
                                         *fn_ptr_type, value_id, target);
    }
  }

  // A C++ `std::optional` or `std::variant` converts by value to its
  // `Core.CppCompat` sum type (and a `std::optional` to the `Core.Optional` of
  // its payload), and those back to it. A non-diagnosing conversion, which the
  // caller only tests, builds no control flow.
  if (auto sum_id = TryConvertCppSumType(context, loc_id, value_id,
                                         target.type_id, target.diagnose);
      sum_id.has_value()) {
    return sum_id;
  }

  // Split the qualifiers off the target type.
  // TODO: Most conversions should probably be looking at the unqualified target
  // type.
  auto [target_unqual_type_id, target_quals] =
      context.types().GetUnqualifiedTypeAndQualifiers(target.type_id);
  auto target_unqual_type_inst =
      sem_ir.types().GetAsInst(target_unqual_type_id);

  // A struct {.f_1: T_1, .f_2: T_2, ..., .f_n: T_n} converts to a class type
  // if it converts to the struct type that is the class's representation type
  // (a struct with the same fields as the class, plus a base field where
  // relevant).
  if (auto target_class_type =
          target_unqual_type_inst.TryAs<SemIR::ClassType>()) {
    if (auto src_struct_type =
            sem_ir.types().TryGetAs<SemIR::StructType>(value_type_id)) {
      if (!context.classes()
               .Get(target_class_type->class_id)
               .adapt_id.has_value()) {
        return ConvertStructToClass(
            context, loc_id, *src_struct_type, *target_class_type, value_id,
            target, target_quals.HasAnyOf(SemIR::TypeQualifiers::Partial));
      }
    }
  }

  // A pointer T* converts to [qualified] U* if T is the same as U, or is a
  // class derived from U.
  if (auto target_pointer_type = target_type_inst.TryAs<SemIR::PointerType>()) {
    if (auto src_pointer_type =
            sem_ir.types().TryGetAs<SemIR::PointerType>(value_type_id)) {
      auto target_pointee_id = context.types().GetTypeIdForTypeInstId(
          target_pointer_type->pointee_id);
      auto src_pointee_id =
          context.types().GetTypeIdForTypeInstId(src_pointer_type->pointee_id);
      // Try to complete the pointee types so that we can walk through adapters
      // to their adapted types.
      TryToCompleteClassType(context, target_pointee_id, loc_id);
      TryToCompleteClassType(context, src_pointee_id, loc_id);
      auto [unqual_target_pointee_type_id, target_quals] =
          sem_ir.types().GetTransitiveUnqualifiedAdaptedType(target_pointee_id);
      auto [unqual_src_pointee_type_id, src_quals] =
          sem_ir.types().GetTransitiveUnqualifiedAdaptedType(src_pointee_id);

      // If the qualifiers are incompatible, we can't perform a conversion,
      // except with `unsafe as`.
      if ((src_quals & ~target_quals) != SemIR::TypeQualifiers::None &&
          target.kind != ConversionTarget::Kind::ExplicitUnsafeAs) {
        // TODO: Consider producing a custom diagnostic here for a cast that
        // discards constness.
        return value_id;
      }

      if (unqual_target_pointee_type_id != unqual_src_pointee_type_id) {
        // If there's an inheritance path from target to source, this is a
        // derived to base conversion.
        if (auto path = ComputeInheritancePath(context, loc_id,
                                               unqual_src_pointee_type_id,
                                               unqual_target_pointee_type_id);
            path && !path->empty()) {
          value_id = ConvertDerivedPointerToBasePointer(
              context, loc_id, *src_pointer_type, target.type_id, value_id,
              *path);
        } else {
          // No conversion was possible.
          return value_id;
        }
      }

      // Perform a compatible conversion to add any new qualifiers.
      if (src_quals != target_quals) {
        return AddInst<SemIR::AsCompatible>(
            context, loc_id,
            {.type_id = target.type_id, .source_id = value_id});
      }
      return value_id;
    }
  }

  if (sem_ir.types().Is<SemIR::FacetType>(target.type_id)) {
    auto type_value_id = SemIR::TypeInstId::None;

    // A tuple of types converts to type `type`.
    if (sem_ir.types().Is<SemIR::TupleType>(value_type_id)) {
      type_value_id =
          ConvertTupleToType(context, loc_id, value_id, value_type_id, target);
    }

    // `{}` converts to `{} as type`.
    if (auto struct_type =
            sem_ir.types().TryGetAs<SemIR::StructType>(value_type_id)) {
      if (struct_type->fields_id == SemIR::StructTypeFieldsId::Empty) {
        type_value_id = sem_ir.types().GetTypeInstId(value_type_id);
      }
    }

    if (type_value_id != SemIR::InstId::None) {
      if (target.type_id != SemIR::TypeType::TypeId) {
        // Use the converted `TypeType` value for converting to a facet.
        value_id = type_value_id;
        value_type_id = SemIR::TypeType::TypeId;
      } else {
        // We wanted a `TypeType`, and we've done that.
        return type_value_id;
      }
    }
  }

  // All facets convert to `type` by wrapping the facet in FacetAccessType.
  if (target.type_id == SemIR::TypeType::TypeId &&
      sem_ir.types().IsConstrainedFacetType(value_type_id)) {
    return AddInst<SemIR::FacetAccessType>(
        context, loc_id,
        {.type_id = target.type_id, .facet_value_inst_id = value_id});
  }

  // All facets (including types) can convert into other facets, as long as they
  // satisfy the constraints of the target `FacetType`.
  if (sem_ir.types().IsConstrainedFacetType(target.type_id) &&
      sem_ir.types().Is<SemIR::FacetType>(value_type_id)) {
    // TODO: Runtime facet values should be allowed to convert based on their
    // FacetTypes, but we assume constant values for impl lookup at the moment.
    if (!context.constant_values().Get(value_id).is_constant()) {
      context.TODO(loc_id, "conversion of runtime facet value");
      return SemIR::ErrorInst::InstId;
    }

    // Get the canonical type for which we want to attach a new set of witnesses
    // to match the requirements of the target `FacetType`.
    auto type_inst_id = SemIR::TypeInstId::None;
    if (value_type_id != SemIR::TypeType::TypeId) {
      type_inst_id = AddTypeInst<SemIR::FacetAccessType>(
          context, loc_id,
          {.type_id = SemIR::TypeType::TypeId,
           .facet_value_inst_id = value_id});
    } else {
      type_inst_id = context.types().GetAsTypeInstId(value_id);

      // Shortcut for lossless round trips through a FacetAccessType when
      // converting back to the type of the original symbolic binding facet
      // value.
      //
      // In the case where the FacetAccessType wraps a SymbolicBinding with the
      // exact facet type that we are converting to, the resulting FacetValue
      // would evaluate back to the original SymbolicBinding as its canonical
      // form. We can skip past the whole impl lookup step then and do that
      // here.
      auto facet_value_inst_id =
          GetCanonicalFacet(context.sem_ir(), type_inst_id);
      if (sem_ir.insts().Get(facet_value_inst_id).type_id() == target.type_id) {
        return facet_value_inst_id;
      }
    }

    // Conversion from a facet value (which has type `FacetType`) or a type
    // value (which has type `TypeType`) to a facet value. We can do this if the
    // type satisfies the requirements of the target `FacetType`, as determined
    // by finding impl witnesses for the target FacetType.
    auto lookup_result = LookupImplWitness(
        context, loc_id, sem_ir.constant_values().Get(type_inst_id),
        sem_ir.types().GetConstantId(target.type_id), target.diagnose);
    if (lookup_result.has_value()) {
      if (lookup_result.has_error_value()) {
        return SemIR::ErrorInst::InstId;
      } else {
        // The structural requirements of a template-dependent self were
        // deferred, so the conversion is performed again, as an action, in each
        // specific of the enclosing generic, where the self is concrete and a
        // failure is diagnosed. A delayed action adds none: its specific's
        // concrete counterparts perform it again
        // (`Context::delayed_action_depth`).
        if (target.diagnose &&
            context.constant_values().GetDependence(
                sem_ir.constant_values().Get(type_inst_id)) ==
                SemIR::ConstantDependence::Template &&
            context.delayed_action_depth() == 0 &&
            !context.generic_region_stack().Empty() &&
            FacetTypeHasStructuralRequirements(context, target.type_id)
                .has_value()) {
          AddDependentActionInst(
              context, loc_id,
              SemIR::ConvertToValueAction{
                  .type_id = SemIR::InstType::TypeId,
                  .inst_id = value_id,
                  .target_type_inst_id =
                      context.types().GetTypeInstId(target.type_id)});
        }
        // Note that `FacetValue`'s type is the same `FacetType` that was used
        // to construct the set of witnesses, ie. the query to
        // `LookupImplWitness()`. This ensures that the witnesses are in the
        // same order as the `required_impls()` in the `IdentifiedFacetType` of
        // the `FacetValue`'s type.
        return AddInst<SemIR::FacetValue>(
            context, loc_id,
            {.type_id = target.type_id,
             .type_inst_id = type_inst_id,
             .witnesses_block_id = lookup_result.inst_block_id()});
      }
    } else {
      // If impl lookup fails, don't keep looking for another way to convert.
      // See https://github.com/carbon-language/carbon-lang/issues/5122.
      // TODO: Pass this function into `LookupImplWitness` so it can construct
      // the error add notes explaining failure.
      if (target.diagnose) {
        DiagnoseConversionFailureToConstraintValue(
            context, loc_id, value_id,
            sem_ir.constant_values().Get(type_inst_id), target.type_id);
      }
      return SemIR::ErrorInst::InstId;
    }
  }

  // No builtin conversion applies.
  return value_id;
}

// Given a value expression, form a corresponding initializer that copies from
// that value to the specified target, if it is possible to do so.
static auto PerformCopy(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId expr_id, const ConversionTarget& target)
    -> SemIR::InstId {
  auto expr_loc_id = GetInstLocationOrFallback(context, expr_id, loc_id);
  auto copy_id = BuildUnaryOperator(
      context, expr_loc_id, {.interface_name = CoreIdentifier::Copy}, expr_id,
      target.diagnose, [&] {
        CARBON_DIAGNOSTIC(CopyOfUncopyableType, Error,
                          "cannot copy value of type {0}", TypeOfInstId);
        return context.emitter().Build(expr_loc_id, CopyOfUncopyableType,
                                       expr_id);
      });
  return copy_id;
}

// Tries to form a `ValueAsRef` conversion that extracts the pointer value from
// a value expression with a pointer value representation. Returns the converted
// expression, or None if the conversion was not applicable.
static auto TryMakeValueAsRef(Context& context, SemIR::LocId loc_id,
                              SemIR::InstId expr_id) -> SemIR::InstId {
  auto expr = context.insts().Get(expr_id);

  // If the expression has a pointer value representation, extract that and use
  // it directly.
  if (SemIR::ValueRepr::ForType(context.sem_ir(), expr.type_id()).kind ==
      SemIR::ValueRepr::Pointer) {
    return AddInst<SemIR::ValueAsRef>(
        context, GetInstLocationOrFallback(context, expr_id, loc_id),
        {.type_id = expr.type_id(), .value_id = expr_id});
  }

  return SemIR::InstId::None;
}

// If `expr_id` is a bound method whose object is an initializing expression,
// or a literal with initializing elements, returns a bound method of the same
// function on a temporary holding that object, or on the literal's value.
// Otherwise returns `expr_id`. In a template instantiation, the bound method is
// the result of a `SpliceBlock`, which still computes the object.
static auto MaterializeBoundMethodObject(Context& context,
                                         SemIR::InstId expr_id)
    -> SemIR::InstId {
  auto bound_method_id = expr_id;
  while (auto splice_block =
             context.insts().TryGetAs<SemIR::SpliceBlock>(bound_method_id)) {
    bound_method_id = splice_block->result_id;
  }
  auto bound_method =
      context.insts().TryGetAs<SemIR::BoundMethod>(bound_method_id);
  if (!bound_method) {
    return expr_id;
  }
  auto category =
      SemIR::GetExprCategory(context.sem_ir(), bound_method->object_id);
  auto object_id = SemIR::InstId::None;
  if (SemIR::IsInitializerCategory(category)) {
    object_id =
        MaterializeTemporary(context, SemIR::LocId(bound_method->object_id),
                             bound_method->object_id);
  } else if (category == SemIR::ExprCategory::Mixed) {
    // A literal with initializing elements, as in `(F(), G()).(I.M)`.
    object_id = ConvertToValueOrRefExpr(context, bound_method->object_id);
  } else {
    return expr_id;
  }
  return AddInst<SemIR::BoundMethod>(
      context, SemIR::LocId(expr_id),
      {.type_id = bound_method->type_id,
       .object_id = object_id,
       .function_decl_id = bound_method->function_decl_id});
}

// Returns the Core interface name to use for a given kind of conversion.
static auto GetConversionInterfaceName(ConversionTarget::Kind kind)
    -> CoreIdentifier {
  switch (kind) {
    case ConversionTarget::Kind::ExplicitAs:
      return CoreIdentifier::As;
    case ConversionTarget::Kind::ExplicitUnsafeAs:
      return CoreIdentifier::UnsafeAs;
    default:
      return CoreIdentifier::ImplicitAs;
  }
}

// Returns whether both types are the same pointer type in C++, so that they
// differ at most in which pointers can be null.
static auto IsSameCppPointer(Context& context, SemIR::TypeId lhs_id,
                             SemIR::TypeId rhs_id) -> bool {
  auto lhs = MapToCppType(context, lhs_id, /*diagnose=*/false);
  auto rhs = MapToCppType(context, rhs_id, /*diagnose=*/false);
  return !lhs.isNull() && !rhs.isNull() && lhs->isObjectPointerType() &&
         lhs.getCanonicalType().getUnqualifiedType() ==
             rhs.getCanonicalType().getUnqualifiedType();
}

// Performs a user-defined conversion of `expr_id` to `target`, by calling a
// function from a suitable conversion interface.
static auto PerformUserDefinedConversion(Context& context, SemIR::LocId loc_id,
                                         SemIR::InstId expr_id,
                                         ConversionTarget target)
    -> SemIR::InstId {
  auto source_type_id = context.insts().Get(expr_id).type_id();
  if (source_type_id == target.type_id) {
    return expr_id;
  }

  // The prelude's `const U as ImplicitAs(T)` forwards to `U as ImplicitAs(T)`
  // after removing `const` from its value. Perform this forwarding at the
  // caller for `IntLiteral`, where the conversion needs a constant value
  // that the body of a runtime function cannot supply. A more specific impl
  // for `const U` still wins.
  if (target.kind == ConversionTarget::Kind::Value &&
      context.types().Is<SemIR::IntLiteralType>(target.type_id) &&
      context.types().Is<SemIR::ConstType>(source_type_id) &&
      context.types().IsComplete(source_type_id) &&
      IsOperatorImplCoreBlanket(context, loc_id, CoreIdentifier::ImplicitAs,
                                source_type_id, target.type_id,
                                /*const_self=*/true)) {
    auto inner_id =
        context.types().GetAs<SemIR::ConstType>(source_type_id).inner_id;
    expr_id = ConvertToValueOfType(
        context, loc_id, expr_id,
        context.types().GetTypeIdForTypeInstId(inner_id), target.diagnose);
  }

  SemIR::InstId interface_args[] = {
      context.types().GetTypeInstId(target.type_id)};
  Operator op = {
      .interface_name = GetConversionInterfaceName(target.kind),
      .interface_args_ref = interface_args,
      .op_name = CoreIdentifier::Convert,
  };
  expr_id =
      BuildUnaryOperator(context, loc_id, op, expr_id, target.diagnose, [&] {
        int target_kind_for_diag =
            target.kind == ConversionTarget::Kind::ExplicitAs         ? 1
            : target.kind == ConversionTarget::Kind::ExplicitUnsafeAs ? 2
                                                                      : 0;
        if (context.types().Is<SemIR::FacetType>(target.type_id)) {
          CARBON_DIAGNOSTIC(
              ConversionFailureNonTypeToFacet, Error,
              "cannot{0:=0: implicitly|:} convert non-type value of type {1} "
              "{2:to|into type implementing} {3}"
              "{0:=1: with `as`|=2: with `unsafe as`|:}",
              Diagnostics::IntAsSelect, TypeOfInstId, Diagnostics::BoolAsSelect,
              SemIR::TypeId);
          return context.emitter().Build(
              loc_id, ConversionFailureNonTypeToFacet, target_kind_for_diag,
              expr_id, target.type_id == SemIR::TypeType::TypeId,
              target.type_id);
        } else {
          CARBON_DIAGNOSTIC(
              ConversionFailure, Error,
              "cannot{0:=0: implicitly|:} convert expression of type "
              "{1} to {2}{0:=1: with `as`|=2: with `unsafe as`|:}",
              Diagnostics::IntAsSelect, TypeOfInstId, SemIR::TypeId);
          return context.emitter().Build(loc_id, ConversionFailure,
                                         target_kind_for_diag, expr_id,
                                         target.type_id);
        }
      });

  // A C++ conversion function can return an object of a class that is derived
  // from the target, or a pointer that can be null where the target can't.
  // `CheckRefBindingConversion` does this for a reference binding.
  auto result_type_id = context.insts().Get(expr_id).type_id();
  if (expr_id != SemIR::ErrorInst::InstId && !target.is_ref_binding() &&
      result_type_id != target.type_id) {
    if (IsSameCppPointer(context, result_type_id, target.type_id)) {
      // TODO: A null pointer must not become a Carbon `T*`. See
      // `interop/cpp_conversion_function_to_null_pointer.carbon` in the
      // conformance suite.
      return AddInst<SemIR::AsCompatible>(
          context, loc_id,
          {.type_id = target.type_id,
           .source_id = ConvertToValueExpr(context, expr_id)});
    }
    // Convert an object like any other expression of its type.
    expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
    return PerformUserDefinedConversion(context, loc_id, expr_id, target);
  }

  // Pull a value directly out of the initializer if possible and wanted.
  // TODO: Should this be done as part of category conversion instead?
  if (expr_id != SemIR::ErrorInst::InstId &&
      SemIR::GetExprCategory(context.sem_ir(), expr_id) ==
          SemIR::ExprCategory::ReprInitializing &&
      CanUseValueOfInitializer(context.sem_ir(), target.type_id, target.kind)) {
    expr_id = AddInst<SemIR::ValueOfInitializer>(
        context, loc_id, {.type_id = target.type_id, .init_id = expr_id});
  }

  return expr_id;
}

// Checks that the reference `target` can bind to `expr_id`, the result of
// converting `source_id` to its type. The reference binds to the object that
// `source_id` refers to, or to a base class subobject of it, so a conversion
// that made a new object is an error. The only other object that it can bind to
// is the one that a C++ conversion function returns a reference to.
//
// Returns the expression to bind to, or an `ErrorInst`.
static auto CheckRefBindingConversion(Context& context, SemIR::LocId loc_id,
                                      SemIR::InstId source_id,
                                      SemIR::InstId expr_id,
                                      ConversionTarget& target)
    -> SemIR::InstId {
  auto source_type_id = context.insts().Get(source_id).type_id();
  if (!target.is_ref_binding() || source_type_id == target.type_id ||
      expr_id == SemIR::ErrorInst::InstId) {
    return expr_id;
  }

  auto is_ref = [&] {
    auto category = SemIR::GetExprCategory(context.sem_ir(), expr_id);
    return SemIR::IsRefCategory(category) ||
           category == SemIR::ExprCategory::Dependent;
  };
  if (is_ref()) {
    // The object that a C++ conversion function returns a reference to can be
    // of a class that is derived from the target, or less qualified.
    if (context.insts().Get(expr_id).type_id() != target.type_id) {
      expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
    }
    if (expr_id == SemIR::ErrorInst::InstId ||
        (context.insts().Get(expr_id).type_id() == target.type_id &&
         is_ref())) {
      return expr_id;
    }
  }

  // TODO: Don't allow passing a copy of a pointer variable to a C++ function
  // that takes a reference to a pointer that can be null: what the function
  // writes there is lost. Forwarding references that lost non-nullability
  // during deduction are handled separately in caller pattern matching.
  auto pointer_id = is_ref() ? expr_id : source_id;
  auto target_class =
      context.types().TryGetAs<SemIR::ClassType>(target.type_id);
  if (target.is_cpp_argument && target_class &&
      SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), *target_class)
              .kind == SemIR::RecognizedTypeInfo::Optional &&
      context.types().Is<SemIR::PointerType>(
          context.insts().Get(pointer_id).type_id()) &&
      IsValidExprCategoryForConversionTarget(
          SemIR::GetExprCategory(context.sem_ir(), pointer_id), target.kind)) {
    target.kind = ConversionTarget::Kind::UnmarkedRefParam;
    return expr_id;
  }

  if (target.diagnose) {
    CARBON_DIAGNOSTIC(ConversionFailureRefBinding, Error,
                      "cannot bind reference of type {0} to expression of type "
                      "{1}",
                      SemIR::TypeId, TypeOfInstId);
    context.emitter().Emit(loc_id, ConversionFailureRefBinding, target.type_id,
                           source_id);
  }
  return SemIR::ErrorInst::InstId;
}

// State machine for performing category conversions.
class CategoryConverter {
 public:
  // Constructs a converter which converts an expression at the given location
  // to the given conversion target.
  CategoryConverter(Context& context, SemIR::LocId loc_id,
                    ConversionTarget& target)
      : context_(context),
        sem_ir_(context.sem_ir()),
        loc_id_(loc_id),
        target_(target) {}

  // Converts expr_id to the target specified in the constructor, and returns
  // the converted inst.
  auto Convert(SemIR::InstId expr_id) && -> SemIR::InstId {
    auto category = SemIR::GetExprCategory(sem_ir_, expr_id);
    while (true) {
      if (expr_id == SemIR::ErrorInst::InstId) {
        return expr_id;
      }
      CARBON_KIND_SWITCH(DoStep(expr_id, category)) {
        case CARBON_KIND(NextStep next_step): {
          CARBON_CHECK(next_step.expr_id != SemIR::InstId::None);
          expr_id = next_step.expr_id;
          category = next_step.category;
          break;
        }
        case CARBON_KIND(Done done): {
          return done.expr_id;
        }
      }
    }
  }

 private:
  // State that indicates there's more work to be done. As a convenience,
  // if expr_id is SemIR::ErrorInst::InstId, this is equivalent to
  // Done{SemIR::ErrorInst::InstId}.
  struct NextStep {
    // The inst to convert.
    SemIR::InstId expr_id;
    // The category of expr_id.
    SemIR::ExprCategory category;
  };

  // State that indicates we've finished category conversion.
  struct Done {
    // The result of the conversion.
    SemIR::InstId expr_id;
  };

  using State = std::variant<NextStep, Done>;

  // Performs the first step of converting `expr_id` with category `category`
  // to the target specified in the constructor, and returns the state after
  // that step.
  auto DoStep(SemIR::InstId expr_id, SemIR::ExprCategory category) const
      -> State;

  Context& context_;
  SemIR::File& sem_ir_;
  SemIR::LocId loc_id_;
  const ConversionTarget& target_;
};

auto CategoryConverter::DoStep(const SemIR::InstId expr_id,
                               const SemIR::ExprCategory category) const
    -> State {
  CARBON_DCHECK(SemIR::GetExprCategory(sem_ir_, expr_id) == category);
  switch (category) {
    case SemIR::ExprCategory::NotExpr:
    case SemIR::ExprCategory::Mixed:
    case SemIR::ExprCategory::Pattern:
      CARBON_FATAL("Unexpected expression {0} after builtin conversions",
                   sem_ir_.insts().Get(expr_id));
    case SemIR::ExprCategory::RefTagged:
      CARBON_FATAL("Should have stripped ref tags already");

    case SemIR::ExprCategory::Error:
      return Done{SemIR::ErrorInst::InstId};

    case SemIR::ExprCategory::Dependent:
      if (target_.kind == ConversionTarget::Kind::Value) {
        // The result is known to be a value, so record that in the action:
        // a binding of it, and every use of the binding, then has the value
        // category in the definition, as it does on instantiation.
        auto type_inst_id = context_.types().GetTypeInstId(
            context_.insts().Get(expr_id).type_id());
        return Done{AddDependentActionSplice<SemIR::ConvertToValueAction>(
            context_, loc_id_,
            {.type_id = SemIR::InstType::TypeId,
             .inst_id = expr_id,
             .target_type_inst_id = type_inst_id},
            type_inst_id)};
      }
      return Done{AddDependentActionSplice<SemIR::ConvertToCategoryAction>(
          context_, loc_id_,
          {.type_id = SemIR::InstType::TypeId,
           .inst_id = expr_id,
           .conversion_kind = target_.kind},
          context_.types().GetTypeInstId(
              context_.insts().Get(expr_id).type_id()))};

    case SemIR::ExprCategory::InPlaceInitializing:
    case SemIR::ExprCategory::ReprInitializing:
      if (target_.is_initializer()) {
        // Overwrite the initializer's storage argument with the inst currently
        // at target_.storage_id, if both are present and the storage argument
        // hasn't already been set.
        auto new_storage_id =
            OverwriteTemporaryStorageArg(context_, expr_id, target_);

        // If in-place initialization was requested, and it hasn't already
        // happened, ensure it happens now.
        if (target_.kind == ConversionTarget::Kind::InPlaceInitializing &&
            !IsInPlaceInitializing(context_, expr_id, category)) {
          target_.storage_access_block->InsertHere();
          CARBON_CHECK(new_storage_id.has_value());
          return Done{AddInst<SemIR::InPlaceInit>(context_, loc_id_,
                                                  {.type_id = target_.type_id,
                                                   .src_id = expr_id,
                                                   .dest_id = new_storage_id})};
        }
        return Done{expr_id};
      }

      if (target_.kind == ConversionTarget::Kind::Discarded) {
        DiscardInitializer(context_, loc_id_, expr_id);
        return Done{expr_id};
      } else if (IsValidExprCategoryForConversionTarget(category,
                                                        target_.kind)) {
        return Done{expr_id};
      } else {
        // Commit to using a temporary for this initializing expression.
        // TODO: Don't create a temporary if the initializing representation is
        // already a value representation.
        // TODO: If the target is DurableRef, materialize a VarStorage instead
        // of a TemporaryStorage to lifetime-extend.
        return NextStep{
            .expr_id = MaterializeTemporary(context_, loc_id_, expr_id),
            .category = SemIR::ExprCategory::EphemeralRef};
      }

    case SemIR::ExprCategory::DurableRef:
      if (target_.is_ref_binding()) {
        return Done{expr_id};
      }
      [[fallthrough]];

    case SemIR::ExprCategory::EphemeralRef:
      // If a reference expression is an acceptable result, we're done.
      if (target_.kind == ConversionTarget::Kind::ValueOrRef ||
          target_.kind == ConversionTarget::Kind::Discarded ||
          target_.kind == ConversionTarget::Kind::CppThunkRef ||
          target_.kind == ConversionTarget::Kind::UnmarkedRefParam) {
        return Done{expr_id};
      }

      // If we have a reference and don't want one, form a value binding.
      // TODO: Support types with custom value representations.
      return NextStep{
          .expr_id = AddInst<SemIR::AcquireValue>(
              context_, GetInstLocationOrFallback(context_, expr_id, loc_id_),
              {.type_id = target_.type_id, .value_id = expr_id}),
          .category = SemIR::ExprCategory::Value};

    case SemIR::ExprCategory::Value:
      if (target_.kind == ConversionTarget::Kind::DurableRef) {
        if (target_.diagnose) {
          CARBON_DIAGNOSTIC(ConversionFailureNonRefToRef, Error,
                            "cannot bind durable reference to non-reference "
                            "value of type {0}",
                            SemIR::TypeId);
          context_.emitter().Emit(loc_id_, ConversionFailureNonRefToRef,
                                  target_.type_id);
        }
        return Done{SemIR::ErrorInst::InstId};
      }

      if (target_.kind == ConversionTarget::Kind::RefParam ||
          target_.kind == ConversionTarget::Kind::UnmarkedRefParam) {
        if (target_.diagnose) {
          CARBON_DIAGNOSTIC(ValueForRefParam, Error,
                            "value expression passed to reference parameter");
          context_.emitter().Emit(loc_id_, ValueForRefParam);
        }
        return Done{SemIR::ErrorInst::InstId};
      }

      // When initializing a C++ thunk parameter, try to pass a value "by
      // reference".
      if (target_.kind == ConversionTarget::Kind::CppThunkRef) {
        if (auto result_id = TryMakeValueAsRef(context_, loc_id_, expr_id);
            result_id.has_value()) {
          return Done{result_id};
        }
        // Otherwise, fall through to make a copy.
      }

      // When initializing from a value, perform a copy.
      if (target_.is_initializer() ||
          target_.kind == ConversionTarget::Kind::CppThunkRef) {
        auto copy_id = PerformCopy(context_, loc_id_, expr_id, target_);
        if (copy_id == SemIR::ErrorInst::InstId) {
          return Done{SemIR::ErrorInst::InstId};
        }
        return NextStep{.expr_id = copy_id,
                        .category = SemIR::GetExprCategory(sem_ir_, copy_id)};
      }

      return Done{expr_id};
  }
}

// Performs any necessary category conversions to convert `expr_id` to `target`.
static auto PerformCategoryConversion(Context& context, SemIR::LocId loc_id,
                                      SemIR::InstId expr_id,
                                      ConversionTarget target)
    -> SemIR::InstId {
  // For `as`, don't perform any value category conversions. In particular, an
  // identity conversion shouldn't change the expression category.
  if (target.is_explicit_as()) {
    return expr_id;
  }
  return CategoryConverter(context, loc_id, target).Convert(expr_id);
}

// Returns the operand of `arg` if it names an instruction whose value is used.
static auto GetInstOperand(SemIR::IdAndKind arg) -> SemIR::InstId {
  if (auto id = arg.TryAs<SemIR::InstId>()) {
    return *id;
  }
  if (auto id = arg.TryAs<SemIR::DestInstId>()) {
    return *id;
  }
  return SemIR::InstId::None;
}

// Returns whether `inst_id` allocates storage: such an instruction is one
// object, which every use must share, so it is never copied.
static auto IsStorageRoot(Context& context, SemIR::InstId inst_id) -> bool {
  return context.insts()
      .IsOneOf<SemIR::VarStorage, SemIR::TemporaryStorage,
               SemIR::AssignStorage>(inst_id);
}

// Prepares the storage of a template-dependent initialization for an
// `InitializeAction`. The instructions in the pending storage access block
// that `target.storage_id` depends on are copied into a `SpliceBlock` that is
// in no block, whose `InstValue` is returned as the action's storage; the
// action adds the copies to its own storage access block in each specific. A
// pending storage root (the `for` cursor's `VarStorage`, a temporary) is not
// copied: the pending block is inserted here, so that the root precedes the
// action's splice, or where the initializer `init_id` is evaluated, if that
// needs the root. Returns `target.storage_id` if nothing is pending.
static auto CloneStorageAccessChain(Context& context, SemIR::LocId loc_id,
                                    SemIR::InstId init_id,
                                    const ConversionTarget& target)
    -> SemIR::InstId {
  auto pending = target.storage_access_block->insts();
  llvm::SmallVector<SemIR::InstId> worklist = {target.storage_id};
  llvm::SmallVector<SemIR::InstId> chain_ids;
  while (!worklist.empty()) {
    auto inst_id = worklist.pop_back_val();
    if (!llvm::is_contained(pending, inst_id) ||
        llvm::is_contained(chain_ids, inst_id)) {
      continue;
    }
    chain_ids.push_back(inst_id);
    auto inst = context.insts().Get(inst_id);
    for (auto arg : {inst.arg0_and_kind(), inst.arg1_and_kind()}) {
      if (auto operand_id = GetInstOperand(arg); operand_id.has_value()) {
        worklist.push_back(operand_id);
      }
    }
  }
  if (chain_ids.empty()) {
    return target.storage_id;
  }
  // The chain in block order, which is an order in which operands precede
  // their uses.
  llvm::SmallVector<SemIR::InstId> ordered;
  for (auto inst_id : pending) {
    if (llvm::is_contained(chain_ids, inst_id)) {
      ordered.push_back(inst_id);
    }
  }
  if (llvm::any_of(ordered, [&](SemIR::InstId inst_id) {
        return IsStorageRoot(context, inst_id);
      })) {
    PlacePendingStorage(context, init_id, target.storage_access_block);
    target.storage_access_block->InsertHere();
  }
  // Copy the non-root instructions, remapping operands that name an earlier
  // copy.
  Map<SemIR::InstId, SemIR::InstId> copies;
  llvm::SmallVector<SemIR::InstId> copy_ids;
  for (auto inst_id : ordered) {
    if (IsStorageRoot(context, inst_id)) {
      continue;
    }
    auto loc_and_inst = context.insts().GetWithLocId(inst_id);
    auto remap = [&](SemIR::IdAndKind arg) -> int32_t {
      auto operand_id = GetInstOperand(arg);
      if (operand_id.has_value()) {
        if (auto copy = copies.Lookup(operand_id)) {
          return copy.value().index;
        }
      }
      return arg.value();
    };
    loc_and_inst.inst.SetArgs(remap(loc_and_inst.inst.arg0_and_kind()),
                              remap(loc_and_inst.inst.arg1_and_kind()));
    auto copy_id = AddInstInNoBlock(context, loc_and_inst);
    copies.Insert(inst_id, copy_id);
    copy_ids.push_back(copy_id);
  }
  if (copy_ids.empty()) {
    return target.storage_id;
  }
  auto block_id = AddInstInNoBlock<SemIR::SpliceBlock>(
      context, loc_id,
      {.type_id = SemIR::InstType::TypeId,
       .block_id = context.inst_blocks().Add(copy_ids),
       .result_id = copies.Lookup(target.storage_id).value()});
  return context.constant_values().GetInstId(context.constants().GetOrAdd(
      SemIR::InstValue{.type_id = SemIR::InstType::TypeId, .inst_id = block_id},
      SemIR::ConstantDependence::None));
}

// In a specific, converts `expr_id` to the initializer `target`.
static auto PerformTemplateInitialization(Context& context, SemIR::LocId loc_id,
                                          SemIR::InstId expr_id,
                                          ConversionTarget target)
    -> SemIR::InstId {
  // As in `Convert`.
  if (!CheckValueIsNotStructuralRequirement(context, loc_id, expr_id,
                                            /*diagnose=*/true)) {
    expr_id = SemIR::ErrorInst::InstId;
  }
  expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
  expr_id = PerformUserDefinedConversion(context, loc_id, expr_id, target);
  return PerformCategoryConversion(context, loc_id, expr_id, target);
}

// If the conversion from `expr_id` to `target` is template-dependent, adds and
// returns a conversion action. Otherwise, returns InstId::None.
static auto AddConvertActionIfDependent(Context& context, SemIR::LocId loc_id,
                                        SemIR::InstId expr_id,
                                        ConversionTarget target)
    -> SemIR::InstId {
  if (context.insts().Get(expr_id).type_id() == target.type_id) {
    // No type conversion is required. A template-dependent operand that is not
    // already an initializer still needs a copy into the target's storage, and
    // how it is copied (element by element for a struct, tuple or array value,
    // through `Core.Copy` otherwise) is known only for a concrete type, so
    // that copy is deferred, with its storage, below.
    if (!target.is_initializer() || !target.storage_id.has_value() ||
        SemIR::IsInitializerCategory(
            SemIR::GetExprCategory(context.sem_ir(), expr_id))) {
      return SemIR::InstId::None;
    }
  }

  // Compute the dependence that the action we create below is going to have. We
  // do this separately from building the action in order to avoid creating the
  // argument bundle in the case where we're not deferring conversion.
  if (OperandDependence(context.sem_ir(), SemIR::MetaInstId(expr_id)) <
          SemIR::ConstantDependence::Template &&
      OperandDependence(context.sem_ir(), target.type_id) <
          SemIR::ConstantDependence::Template) {
    return SemIR::InstId::None;
  }

  auto target_type_inst_id = context.types().GetTypeInstId(target.type_id);

  if (target.storage_id.has_value()) {
    // The action carries its own copy of the
    // instructions that compute `target.storage_id` from the pending storage
    // access block, so that each specific can place them where the
    // initialization needs them (in place of a storage argument of the
    // initializer, as `MergeReplacing` does for a concrete initialization);
    // the template's own body keeps the originals for its other uses. The
    // copy rides in `storage_access_block_id`, as upstream's moved block does.
    auto action_storage_id =
        CloneStorageAccessChain(context, loc_id, expr_id, target);
    auto storage_access_block_id = action_storage_id == target.storage_id
                                       ? SemIR::InstId::None
                                       : action_storage_id;

    // Create the initialization action.
    return AddDependentActionSplice<SemIR::InitializeAction>(
        context, loc_id,
        {.type_id = SemIR::InstType::TypeId,
         .init_id = expr_id,
         .target_id =
             context.bundles().AddCanonical(SemIR::InitializeAction::Target{
                 .target_type_inst_id = target_type_inst_id,
                 .storage_id = target.storage_id,
                 .storage_access_block_id = storage_access_block_id,
                 .in_place = SemIR::BoolValue::From(
                     target.kind ==
                     ConversionTarget::Kind::InPlaceInitializing)})},
        target_type_inst_id);
  }

  // We don't use `HandleAction` here because it would call `PerformAction`
  // inline if it's performable, which would lead to infinite recursion.
  switch (target.kind) {
    case ConversionTarget::Kind::NoOp: {
      CARBON_FATAL("Already handled");
    }
    case ConversionTarget::Kind::CppThunkRef: {
      CARBON_FATAL("Should never be dependent");
    }
    case ConversionTarget::Kind::Value: {
      // Special-cased action for the case where we know the target category.
      return AddDependentActionSplice<SemIR::ConvertToValueAction>(
          context, loc_id,
          {.type_id = SemIR::InstType::TypeId,
           .inst_id = expr_id,
           .target_type_inst_id = target_type_inst_id},
          target_type_inst_id);
    }
    case ConversionTarget::Kind::ValueOrRef:
    case ConversionTarget::Kind::DurableRef:
    case ConversionTarget::Kind::RefParam:
    case ConversionTarget::Kind::UnmarkedRefParam:
    case ConversionTarget::Kind::ExplicitAs:
    case ConversionTarget::Kind::ExplicitUnsafeAs:
    case ConversionTarget::Kind::Initializing:
    case ConversionTarget::Kind::InPlaceInitializing: {
      return AddDependentActionSplice<SemIR::ConvertAction>(
          context, loc_id,
          {.type_id = SemIR::InstType::TypeId,
           .inst_id = expr_id,
           .target_id =
               context.bundles().AddCanonical(SemIR::ConvertAction::Target{
                   .target_type_inst_id = target_type_inst_id,
                   .conversion_kind = target.kind})},
          target_type_inst_id);
    }

    case ConversionTarget::Kind::Discarded: {
      // No type conversion is necessary. We may still form an action as part of
      // category conversion.
      break;
    }
  }

  return SemIR::InstId::None;
}

// A value or an initializer that names or holds a `template constraint`
// requirement, by its type or as a bound method, is refused
// (`CheckValueIsNotStructuralRequirement`;
// docs/design/generics/template_constraints.md, "Name lookup"). A reference
// kept a reference reads no value, as taking its address does not, and is not
// refused: bound to a `ref` parameter or binding (the callee's own `ref self`
// and the storage of a `var` pattern or parameter included), used as a member
// access base, or discarded. So a class, tuple, struct or array with an element
// of a requirement's type is destroyed through the `ref self` of its
// synthesized `Destroy.Op` (custom_witness.cpp `MakeSubobjectDestroyOpBody`).
static auto CheckConversionIsNotOfStructuralRequirement(
    Context& context, SemIR::LocId loc_id, SemIR::InstId expr_id,
    ConversionTarget::Kind kind, bool diagnose) -> bool {
  switch (kind) {
    case ConversionTarget::Kind::NoOp:
    case ConversionTarget::Kind::ValueOrRef:
    case ConversionTarget::Kind::DurableRef:
    case ConversionTarget::Kind::RefParam:
    case ConversionTarget::Kind::UnmarkedRefParam:
    case ConversionTarget::Kind::Discarded: {
      auto object_id = expr_id;
      if (auto ref_tag = context.insts().TryGetAs<SemIR::RefTagExpr>(expr_id)) {
        object_id = ref_tag->expr_id;
      }
      if (SemIR::IsRefCategory(
              SemIR::GetExprCategory(context.sem_ir(), object_id))) {
        return true;
      }
      break;
    }
    default:
      break;
  }
  return CheckValueIsNotStructuralRequirement(context, loc_id, expr_id,
                                              diagnose);
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::ConvertAction action) -> SemIR::InstId {
  const auto& target_bundle = context.bundles().Get(action.target_id);
  // As in `Convert`.
  if (!CheckConversionIsNotOfStructuralRequirement(
          context, loc_id, action.inst_id, target_bundle.conversion_kind,
          /*diagnose=*/true)) {
    return SemIR::ErrorInst::InstId;
  }
  // An initializing target always has a storage access block, which the
  // aggregate conversions add element storage to. This action carries no
  // storage, so the block holds only what the conversion itself creates.
  PendingBlock target_block(&context);
  ConversionTarget target = {.kind = target_bundle.conversion_kind,
                             .type_id = context.types().GetTypeIdForTypeInstId(
                                 target_bundle.target_type_inst_id),
                             .storage_access_block = &target_block};

  auto expr_id = MaterializeBoundMethodObject(context, action.inst_id);
  expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
  expr_id = PerformUserDefinedConversion(context, loc_id, expr_id, target);
  expr_id = CheckRefBindingConversion(context, loc_id, action.inst_id, expr_id,
                                      target);
  expr_id = PerformCategoryConversion(context, loc_id, expr_id, target);
  target_block.InsertHere();
  return expr_id;
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::ConvertToCategoryAction action) -> SemIR::InstId {
  // As in `Convert`.
  if (!CheckConversionIsNotOfStructuralRequirement(
          context, loc_id, action.inst_id, action.conversion_kind,
          /*diagnose=*/true)) {
    return SemIR::ErrorInst::InstId;
  }
  PendingBlock target_block(&context);
  ConversionTarget target = {
      .kind = action.conversion_kind,
      .type_id = context.insts().Get(action.inst_id).type_id(),
      .storage_access_block = &target_block};

  auto expr_id = MaterializeBoundMethodObject(context, action.inst_id);
  // An adapter of a tuple or a struct is copied element by element, which the
  // builtin conversion does. For any other category, it would take a type that
  // is passed by copy out of its object, and `DestroyPendingObject` wants that
  // object.
  if (target.is_initializer()) {
    expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
  }
  expr_id = PerformCategoryConversion(context, loc_id, expr_id, target);
  target_block.InsertHere();
  return expr_id;
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::ConvertToValueAction action) -> SemIR::InstId {
  // As in `Convert`.
  if (!CheckValueIsNotStructuralRequirement(context, loc_id, action.inst_id,
                                            /*diagnose=*/true)) {
    return SemIR::ErrorInst::InstId;
  }
  ConversionTarget target = {.kind = ConversionTarget::Kind::Value,
                             .type_id = context.types().GetTypeIdForTypeInstId(
                                 action.target_type_inst_id)};

  auto expr_id = MaterializeBoundMethodObject(context, action.inst_id);
  expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
  expr_id = PerformUserDefinedConversion(context, loc_id, expr_id, target);
  return PerformCategoryConversion(context, loc_id, expr_id, target);
}

auto PerformAction(Context& context, SemIR::SpecificId specific_id,
                   SemIR::LocId loc_id, SemIR::InitializeAction action)
    -> SemIR::InstId {
  const auto& target_bundle = context.bundles().Get(action.target_id);
  PendingBlock target_block(&context);
  // The storage is either an instruction in the
  // template's body or, when the action carries `storage_access_block_id`,
  // the `InstValue` of a copy of the instructions that compute it, which this
  // specific places where the initialization needs them.
  auto storage_id = target_bundle.storage_id;
  if (auto inst_value = context.insts().TryGetAsIfValid<SemIR::InstValue>(
          target_bundle.storage_access_block_id)) {
    auto splice_block =
        context.insts().GetAs<SemIR::SpliceBlock>(inst_value->inst_id);
    for (auto inst_id : context.inst_blocks().Get(splice_block.block_id)) {
      target_block.AddInstId(inst_id);
    }
    storage_id = splice_block.result_id;
  }
  auto target_type_id =
      context.types().GetTypeIdForTypeInstId(target_bundle.target_type_inst_id);
  // A `return` of a template-dependent type initializes the function's return
  // slot (`InitializeExisting`), which a specific has only when the returned
  // type is initialized in place; for any other type the initializer makes its
  // own storage, as the same `return` does where the type is not dependent.
  bool has_storage = !context.insts().Is<SemIR::OutParam>(storage_id) ||
                     SemIR::InitRepr::ForType(context.sem_ir(), target_type_id)
                         .MightBeInPlace();
  auto specific_storage_id =
      has_storage
          ? AddSpecificInstToPendingBlock(target_block, storage_id, specific_id)
          : SemIR::InstId::None;
  ConversionTarget target = {
      .kind = target_bundle.in_place.ToBool() && has_storage
                  ? ConversionTarget::Kind::InPlaceInitializing
                  : ConversionTarget::Kind::Initializing,
      .type_id = target_type_id,
      .storage_id = specific_storage_id,
      .storage_access_block = &target_block};

  // Form a specific initializer and initialize from it.
  auto expr_id = AddSpecificInst(context, action.init_id, specific_id);
  return PerformTemplateInitialization(context, loc_id, expr_id, target);
}

// Returns true if converting `expr_id` to `target` requires `target.type_id`
// to be complete.
static auto ConversionNeedsCompleteTarget(Context& context,
                                          SemIR::InstId expr_id,
                                          ConversionTarget target) -> bool {
  auto source_type_id = context.insts().Get(expr_id).type_id();

  // We allow conversion to incomplete facet types, since their representation
  // is fixed. This allows us to support using the `Self` of an interface inside
  // its definition.
  if (context.types().Is<SemIR::FacetType>(target.type_id)) {
    return false;
  }

  // If the types are the same, we only have to worry about form conversions.
  if (source_type_id == target.type_id) {
    auto source_category = SemIR::GetExprCategory(context.sem_ir(), expr_id);

    // If there's no form conversion and no type conversion, the conversion is
    // a no-op, so we don't need a complete type.
    if (IsValidExprCategoryForConversionTarget(source_category, target.kind)) {
      return false;
    }
  }

  return true;
}

auto Convert(Context& context, SemIR::LocId loc_id, SemIR::InstId expr_id,
             ConversionTarget target) -> SemIR::InstId {
  // A bound method's object can be an initializing expression, which only a
  // call consumes (see `PerformMemberAccess`). Any other use of the bound
  // method, such as discarding it or putting it in a tuple, materializes the
  // object, so that it is initialized and destroyed. The conversion actions
  // that replay this in a template instantiation do the same.
  expr_id = MaterializeBoundMethodObject(context, expr_id);

  auto& sem_ir = context.sem_ir();
  auto orig_expr_id = expr_id;

  // Start by making sure both sides are non-errors. If any part is an error,
  // the result is an error and we shouldn't diagnose.
  if (sem_ir.insts().Get(expr_id).type_id() == SemIR::ErrorInst::TypeId ||
      target.type_id == SemIR::ErrorInst::TypeId) {
    return SemIR::ErrorInst::InstId;
  }

  auto starting_category = SemIR::GetExprCategory(sem_ir, expr_id);
  if (starting_category == SemIR::ExprCategory::NotExpr) {
    // TODO: We currently encounter this for use of namespaces and functions.
    // We should provide a better diagnostic for inappropriate use of
    // namespace names, and allow use of functions as values.
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(UseOfNonExprAsValue, Error,
                        "expression cannot be used as a value");
      context.emitter().Emit(
          GetInstLocationOrFallback(context, expr_id, loc_id),
          UseOfNonExprAsValue);
    }
    return SemIR::ErrorInst::InstId;
  }

  // An `overload fn` set is only usable as the callee of a call
  // (docs/design/functions_overloading.md, "Naming an overload set"): whatever
  // the target, converting the set value is an error. The callee of a call
  // never passes through here, so calls are unaffected.
  if (auto overload_set_type =
          sem_ir.types().TryGetAsIfValid<SemIR::OverloadSetType>(
              sem_ir.insts().Get(expr_id).type_id())) {
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(OverloadSetNotCallee, Error,
                        "overload set `{0}` can only be used as the callee of "
                        "a call",
                        SemIR::NameId);
      context.emitter().Emit(expr_id, OverloadSetNotCallee,
                             sem_ir.overload_sets()
                                 .Get(overload_set_type->overload_set_id)
                                 .name_id);
    }
    return SemIR::ErrorInst::InstId;
  }

  // A value or an initializer that names or holds a `template constraint`
  // requirement is refused, and a reference kept a reference is not
  // (`CheckConversionIsNotOfStructuralRequirement`). A template replays this
  // check when it converts at instantiation (the `PerformAction` overloads
  // above).
  if (!CheckConversionIsNotOfStructuralRequirement(
          context, loc_id, expr_id, target.kind, target.diagnose)) {
    return SemIR::ErrorInst::InstId;
  }

  if (target.kind == ConversionTarget::Kind::NoOp) {
    CARBON_CHECK(target.type_id == sem_ir.insts().Get(expr_id).type_id());
    return expr_id;
  }

  // Handle `ref`-tagged expressions. After this point, `RefParam` and
  // `DurableRef` differ only in how a non-reference expression is diagnosed.
  if (starting_category == SemIR::ExprCategory::RefTagged) {
    if (target.kind != ConversionTarget::Kind::RefParam) {
      if (target.diagnose) {
        CARBON_DIAGNOSTIC(RefTagNoRefParam, Error,
                          "`ref` tag is not an argument to a `ref` parameter");
        context.emitter().Emit(
            GetInstLocationOrFallback(context, expr_id, loc_id),
            RefTagNoRefParam);
      }
      return SemIR::ErrorInst::InstId;
    }
    if (auto specific_inst =
            sem_ir.insts().TryGetAs<SemIR::SpecificInst>(expr_id)) {
      // A `ref`-tagged argument of a C++ call deferred to a specific is the
      // generic's `RefTagExpr` in that specific: its operand is taken in the
      // same specific.
      expr_id =
          AddSpecificInst(context,
                          sem_ir.insts()
                              .GetAs<SemIR::RefTagExpr>(specific_inst->inst_id)
                              .expr_id,
                          specific_inst->specific_id);
    } else {
      expr_id = sem_ir.insts().GetAs<SemIR::RefTagExpr>(expr_id).expr_id;
    }
    starting_category = SemIR::GetExprCategory(sem_ir, expr_id);
  } else if (target.kind == ConversionTarget::Kind::RefParam) {
    if (target.diagnose) {
      CARBON_DIAGNOSTIC(RefParamNoRefTag, Error,
                        "argument to `ref` parameter not marked with `ref`");
      context.emitter().Emit(
          GetInstLocationOrFallback(context, expr_id, loc_id),
          RefParamNoRefTag);
    }
    return SemIR::ErrorInst::InstId;
  }
  auto original_inner_expr_id = expr_id;

  // TODO: Push this check down to the points where we perform operations that
  // need the type to be complete.
  if (ConversionNeedsCompleteTarget(context, expr_id, target)) {
    if (target.diagnose) {
      if (!RequireCompleteType(context, target.type_id, loc_id, [&] {
            CARBON_CHECK(!target.is_initializer(),
                         "Initialization of incomplete types is expected to be "
                         "caught elsewhere.");
            CARBON_DIAGNOSTIC(IncompleteTypeInValueConversion, Error,
                              "forming value of incomplete type {0}",
                              SemIR::TypeId);
            CARBON_DIAGNOSTIC(IncompleteTypeInConversion, Error,
                              "invalid use of incomplete type {0}",
                              SemIR::TypeId);
            return context.emitter().Build(
                loc_id,
                target.kind == ConversionTarget::Kind::Value
                    ? IncompleteTypeInValueConversion
                    : IncompleteTypeInConversion,
                target.type_id);
          })) {
        return SemIR::ErrorInst::InstId;
      }
    } else {
      if (!TryToCompleteType(context, target.type_id, loc_id)) {
        return SemIR::ErrorInst::InstId;
      }
    }
  }

  // Clear storage_id in cases where it's clearly meaningless, to avoid misuse
  // and simplify the resulting SemIR.
  if (!target.is_initializer() ||
      (target.kind == ConversionTarget::Kind::Initializing &&
       SemIR::InitRepr::ForType(context.sem_ir(), target.type_id).kind ==
           SemIR::InitRepr::None)) {
    target.storage_id = SemIR::InstId::None;
  }

  // The source type doesn't need to be complete, but its completeness can
  // affect the result. For example, we don't know what type it adapts or
  // derives from unless it's complete.
  // TODO: Is there a risk of coherence problems if the source type is
  // incomplete, but a conversion would have been possible or would have behaved
  // differently if it were complete?
  // TODO: We should not need to do this unless we're looking for a base or
  // adapt. But lower crashes without it, so we must be failing to complete a
  // type somewhere else when it is required.
  TryToCompleteClassType(context, context.insts().Get(expr_id).type_id(),
                         loc_id);

  // Check whether any builtin conversion applies.
  expr_id = PerformBuiltinConversion(context, loc_id, expr_id, target);
  if (expr_id == SemIR::ErrorInst::InstId) {
    return expr_id;
  }

  // Defer the action if it's dependent. We do this now rather than before
  // attempting any conversion so that we can still perform builtin conversions
  // on dependent arguments. This matters for things like converting a
  // `template T: SomeInterface` to `type`, where it's important to form a
  // `FacetAccessType` when checking the template. But when running the action
  // later, we need to try builtin conversions again, because one may apply that
  // didn't apply in the template definition.
  if (auto splice_inst_id =
          AddConvertActionIfDependent(context, loc_id, expr_id, target);
      splice_inst_id.has_value()) {
    return splice_inst_id;
  }

  // A conversion from `U` to `const T` that uses the prelude's
  // `impl forall [T: type, U: ImplicitAs(T)] U as ImplicitAs(const T)`, whose
  // `Convert` calls `U`'s `ImplicitAs(T)`, does that here: it converts to `T`
  // through `U as ImplicitAs(T)` and then adds `const`. This keeps a
  // conversion that only the compiler can evaluate, such as one from an
  // integer literal, at the caller, where its operand is still a constant. An
  // `as` or `unsafe as` conversion gets there through the prelude's blanket
  // impls of `As(U)` from `ImplicitAs(U)` and of `UnsafeAs(U)` from `As(U)`.
  // This is done only for a `T` that is passed by copy, where the value and the
  // initializer are the same, so the impl's result is no different.
  if (auto const_type =
          context.types().TryGetAs<SemIR::ConstType>(target.type_id)) {
    auto inner_type_id =
        context.types().GetTypeIdForTypeInstId(const_type->inner_id);
    auto value_type_id = context.insts().Get(expr_id).type_id();
    auto uses_blanket = [&](CoreIdentifier interface_name) {
      return IsOperatorImplCoreBlanket(context, loc_id, interface_name,
                                       value_type_id, target.type_id);
    };
    // The impl lookups below can diagnose an incomplete source type, which the
    // conversion after them would then diagnose again.
    if (value_type_id != inner_type_id && value_type_id != target.type_id &&
        context.types().IsComplete(value_type_id) &&
        context.types().IsComplete(inner_type_id) &&
        SemIR::ValueRepr::ForType(sem_ir, inner_type_id).kind ==
            SemIR::ValueRepr::Copy &&
        (target.kind != ConversionTarget::Kind::ExplicitUnsafeAs ||
         uses_blanket(CoreIdentifier::UnsafeAs)) &&
        (!target.is_explicit_as() || uses_blanket(CoreIdentifier::As)) &&
        uses_blanket(CoreIdentifier::ImplicitAs)) {
      auto inner_id = PerformUserDefinedConversion(
          context, loc_id, expr_id,
          {.kind = target.is_initializer()
                       ? ConversionTarget::Kind::Initializing
                       : ConversionTarget::Kind::Value,
           .type_id = inner_type_id,
           .diagnose = target.diagnose});
      if (inner_id == SemIR::ErrorInst::InstId) {
        return inner_id;
      }
      auto result_id = Convert(context, loc_id, inner_id, target);
      if (result_id == SemIR::ErrorInst::InstId) {
        return result_id;
      }
      return AddInst<SemIR::Converted>(context, loc_id,
                                       {.type_id = target.type_id,
                                        .original_id = orig_expr_id,
                                        .result_id = result_id});
    }
  }

  // If this is not a builtin conversion, try an `ImplicitAs` conversion.
  expr_id = PerformUserDefinedConversion(context, loc_id, expr_id, target);
  expr_id = CheckRefBindingConversion(context, loc_id, original_inner_expr_id,
                                      expr_id, target);

  // Track that we performed a type conversion, if we did so.
  if (original_inner_expr_id != expr_id) {
    expr_id = AddInst<SemIR::Converted>(context, loc_id,
                                        {.type_id = target.type_id,
                                         .original_id = orig_expr_id,
                                         .result_id = expr_id});
  }

  // Now perform any necessary value category conversions.
  return PerformCategoryConversion(context, loc_id, expr_id, target);
}

auto InitializeExisting(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId storage_id, SemIR::InstId value_id,
                        bool for_return) -> SemIR::InstId {
  auto type_id = context.insts().Get(storage_id).type_id();
  if (for_return &&
      !SemIR::InitRepr::ForType(context.sem_ir(), type_id).MightBeInPlace()) {
    // TODO: Is it safe to use storage_id when the init repr is dependent?
    storage_id = SemIR::InstId::None;
  }

  PendingBlock target_block(&context);
  return Convert(context, loc_id, value_id,
                 {.kind = ConversionTarget::Kind::Initializing,
                  .type_id = type_id,
                  .storage_id = storage_id,
                  .storage_access_block = &target_block});
}

auto Initialize(Context& context, SemIR::LocId loc_id,
                SemIR::InstId&& storage_id, PendingBlock&& storage_access_block,
                SemIR::InstId value_id) -> InitializeResult {
  CARBON_CHECK(storage_id.has_value());
  auto type_id = context.insts().Get(storage_id).type_id();
  auto init_depth = context.scope_stack().cleanup_scope_depth();
  auto result_id = Convert(context, loc_id, value_id,
                           {.kind = ConversionTarget::Kind::Initializing,
                            .type_id = type_id,
                            .storage_id = storage_id,
                            .storage_access_block = &storage_access_block});

  // Insert the storage block now, in case it wasn't used by the initializer.
  storage_access_block.InsertHere();
  auto storage_depth = context.scope_stack().cleanup_scope_depth();
  storage_access_block.AddPendingCleanups();
  if (result_id == SemIR::ErrorInst::InstId) {
    return {.storage_id = SemIR::ErrorInst::InstId,
            .init_id = SemIR::ErrorInst::InstId};
  }

  // Pending storage initialized by a call belongs with other call results.
  // A `var` parameter or cursor must die before the temporaries of its own
  // initializer. Count only dependencies added during this conversion.
  auto pending = context.scope_stack().GetCleanupsSince(storage_depth);
  if (!pending.empty()) {
    if (auto index = GetCallCleanupIndex(context, result_id)) {
      auto dependencies = context.scope_stack().GetCleanupsSince(init_depth);
      for (auto id : dependencies.drop_back(pending.size())) {
        *index = std::max(*index, GetCleanupIndex(context, id));
      }
      // Keep the storage after its dependencies on a tie. MergeReplacing
      // can have changed which storage was registered.
      for (auto id : pending) {
        context.cleanup_completion_indices().Insert(id, *index);
      }
    }
  }

  // Find the storage argument. If the storage block was spliced or written over
  // an existing storage argument by `Convert`, the resulting expression will
  // have a storage argument that points to the possibly-rewritten storage
  // instruction, and we can use that. Otherwise, the storage access block will
  // have been inserted above, and we can use `storage_id` unchanged.
  auto storage_arg_id =
      SemIR::FindStorageArgForInitializer(context.sem_ir(), result_id);
  if (storage_arg_id.has_value() &&
      context.insts().Is<SemIR::SpliceInst>(storage_arg_id)) {
    storage_arg_id = ResolveStorageArg(context, storage_arg_id);
  }
  // An adapter of a tuple or a struct is initialized as an object of that type.
  // The caller wants the storage of the adapter.
  if (storage_arg_id.has_value() &&
      context.insts().Get(storage_arg_id).type_id() != type_id) {
    storage_arg_id =
        context.insts().GetAs<SemIR::AsCompatible>(storage_arg_id).source_id;
  }
  return {
      .storage_id = storage_arg_id.has_value() ? storage_arg_id : storage_id,
      .init_id = result_id};
}

auto ConvertToValueExpr(Context& context, SemIR::InstId expr_id)
    -> SemIR::InstId {
  return Convert(context, SemIR::LocId(expr_id), expr_id,
                 {.kind = ConversionTarget::Kind::Value,
                  .type_id = context.insts().Get(expr_id).type_id()});
}

auto ConvertToValueOrRefExpr(Context& context, SemIR::InstId expr_id)
    -> SemIR::InstId {
  return Convert(context, SemIR::LocId(expr_id), expr_id,
                 {.kind = ConversionTarget::Kind::ValueOrRef,
                  .type_id = context.insts().Get(expr_id).type_id()});
}

auto ConvertToValueOfType(Context& context, SemIR::LocId loc_id,
                          SemIR::InstId expr_id, SemIR::TypeId type_id,
                          bool diagnose) -> SemIR::InstId {
  return Convert(context, loc_id, expr_id,
                 {.kind = ConversionTarget::Kind::Value,
                  .type_id = type_id,
                  .diagnose = diagnose});
}

auto ConvertToValueOrRefOfType(Context& context, SemIR::LocId loc_id,
                               SemIR::InstId expr_id, SemIR::TypeId type_id)
    -> SemIR::InstId {
  return Convert(
      context, loc_id, expr_id,
      {.kind = ConversionTarget::Kind::ValueOrRef, .type_id = type_id});
}

// Like ConvertToValueOfType but failure to convert does not result in
// diagnostics. An ErrorInst instruction is still returned on failure.
auto TryConvertToValueOfType(Context& context, SemIR::LocId loc_id,
                             SemIR::InstId expr_id, SemIR::TypeId type_id)
    -> SemIR::InstId {
  return Convert(context, loc_id, expr_id,
                 {.kind = ConversionTarget::Kind::Value,
                  .type_id = type_id,
                  .diagnose = false});
}

auto ConvertToBoolValue(Context& context, SemIR::LocId loc_id,
                        SemIR::InstId value_id) -> SemIR::InstId {
  return ConvertToValueOfType(
      context, loc_id, value_id,
      GetSingletonType(context, SemIR::BoolType::TypeInstId));
}

auto ConvertForExplicitAs(Context& context, Parse::NodeId as_node,
                          SemIR::InstId value_id, SemIR::TypeId type_id,
                          bool unsafe) -> SemIR::InstId {
  return Convert(context, as_node, value_id,
                 {.kind = unsafe ? ConversionTarget::Kind::ExplicitUnsafeAs
                                 : ConversionTarget::Kind::ExplicitAs,
                  .type_id = type_id});
}

// TODO: Consider moving this to pattern_match.h.
auto ConvertCallArgs(Context& context, SemIR::LocId loc_id,
                     SemIR::InstId self_id,
                     llvm::ArrayRef<SemIR::InstId> arg_refs,
                     SemIR::InstId return_arg_id, const SemIR::Function& callee,
                     SemIR::SpecificId callee_specific_id, bool is_desugared)
    -> SemIR::InstBlockId {
  // The caller should have ensured this callee has the right arity, modulo
  // default arguments.
  CARBON_CHECK(
      (self_id.has_value() ? 1 : 0) + arg_refs.size() <=
      context.inst_blocks().GetOrEmpty(callee.param_patterns_id).size());
  // A return argument can only be matched against a return parameter.
  CARBON_CHECK(
      !return_arg_id.has_value() || callee.call_param_ranges.return_size() > 0,
      "Return argument provided for a callee with no return parameter");

  const auto* clang_decl = context.clang_decls().Lookup(callee.first_decl_id());
  return CallerPatternMatch(
      context, loc_id, callee_specific_id, callee.self_param_id,
      callee.param_patterns_id, callee.return_pattern_id, self_id, arg_refs,
      return_arg_id, is_desugared,
      clang_decl && clang_decl->is_imported ? clang_decl : nullptr);
}

auto TypeExpr::ForUnsugared(Context& context, SemIR::TypeId type_id)
    -> TypeExpr {
  return {.inst_id = context.types().GetTypeInstId(type_id),
          .type_id = type_id};
}

static auto DiagnoseTypeExprEvaluationFailure(Context& context,
                                              SemIR::LocId loc_id) -> void {
  CARBON_DIAGNOSTIC(TypeExprEvaluationFailure, Error,
                    "cannot evaluate type expression");
  context.emitter().Emit(loc_id, TypeExprEvaluationFailure);
}

auto ExprAsType(Context& context, SemIR::LocId loc_id, SemIR::InstId value_id,
                bool diagnose) -> TypeExpr {
  auto type_as_inst_id = ConvertToValueOfType(
      context, loc_id, value_id, SemIR::TypeType::TypeId, diagnose);
  if (type_as_inst_id == SemIR::ErrorInst::InstId) {
    return {.inst_id = SemIR::ErrorInst::TypeInstId,
            .type_id = SemIR::ErrorInst::TypeId};
  }

  auto type_as_const_id = context.constant_values().Get(type_as_inst_id);
  if (!type_as_const_id.is_constant()) {
    if (diagnose) {
      DiagnoseTypeExprEvaluationFailure(context, loc_id);
    }
    return {.inst_id = SemIR::ErrorInst::TypeInstId,
            .type_id = SemIR::ErrorInst::TypeId};
  }

  return {
      .inst_id = context.types().GetAsTypeInstId(type_as_inst_id),
      .type_id = context.types().GetTypeIdForTypeConstantId(type_as_const_id)};
}

auto FormExprAsForm(Context& context, SemIR::LocId loc_id,
                    SemIR::InstId value_id) -> Context::FormExpr {
  auto form_inst_id =
      ConvertToValueOfType(context, loc_id, value_id, SemIR::FormType::TypeId);
  if (form_inst_id == SemIR::ErrorInst::InstId) {
    return Context::FormExpr::Error;
  }

  auto form_const_id = context.constant_values().Get(form_inst_id);
  if (!form_const_id.is_constant()) {
    CARBON_DIAGNOSTIC(FormExprEvaluationFailure, Error,
                      "cannot evaluate form expression");
    context.emitter().Emit(loc_id, FormExprEvaluationFailure);
    return Context::FormExpr::Error;
  }

  auto type_inst_id = context.types().GetAsTypeInstId(AddInst(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), loc_id,
                   SemIR::TypeComponentOf{.type_id = SemIR::TypeType::TypeId,
                                          .form_inst_id = form_inst_id})));
  auto type_id = context.types().GetTypeIdForTypeInstId(type_inst_id);
  return {.form_inst_id = form_inst_id,
          .type_component_inst_id = type_inst_id,
          .type_component_id = type_id};
}

auto ReturnExprAsForm(Context& context, SemIR::LocId loc_id,
                      SemIR::InstId value_id) -> Context::FormExpr {
  auto type_inst_id =
      ConvertToValueOfType(context, loc_id, value_id, SemIR::TypeType::TypeId);
  if (type_inst_id == SemIR::ErrorInst::InstId) {
    return Context::FormExpr::Error;
  }
  if (!context.constant_values().Get(type_inst_id).is_constant()) {
    DiagnoseTypeExprEvaluationFailure(context, loc_id);
    return Context::FormExpr::Error;
  }
  auto form_inst_id = AddInst(
      context,
      SemIR::LocIdAndInst::RuntimeVerified(
          context.sem_ir(), loc_id,
          SemIR::InitForm{.type_id = SemIR::FormType::TypeId,
                          .type_component_inst_id =
                              context.types().GetAsTypeInstId(type_inst_id)}));

  auto type_const_id = context.constant_values().Get(type_inst_id);
  CARBON_CHECK(type_const_id.is_constant());

  return {
      .form_inst_id = form_inst_id,
      .type_component_inst_id = context.types().GetAsTypeInstId(type_inst_id),
      .type_component_id =
          context.types().GetTypeIdForTypeConstantId(type_const_id)};
}

auto DiscardExpr(Context& context, SemIR::InstId expr_id) -> void {
  // If we discard an initializing expression, convert it to a value or
  // reference so that it has something to initialize.
  auto expr = context.insts().Get(expr_id);
  Convert(
      context, SemIR::LocId(expr_id), expr_id,
      {.kind = ConversionTarget::Kind::Discarded, .type_id = expr.type_id()});

  // TODO: This will eventually need to do some "do not discard" analysis.
}

auto UnsafeUndoConvert(Context& context, SemIR::LocId loc_id,
                       SemIR::InstId expr_id, SemIR::TypeId type_id)
    -> SemIR::InstId {
  auto source_type_id = context.insts().Get(expr_id).type_id();
  // Preserve type qualifiers.
  auto quals =
      context.types().GetUnqualifiedTypeAndQualifiers(source_type_id).second;
  // A thunk for a virtual override undoes the conversion of its `self` to the
  // class that declares the virtual function, which is found through
  // `base_id`. Follow `base_id` here too: C++ can call that class an ambiguous
  // base when a virtual base holds a second copy of it.
  auto path = TryComputeBaseDeclPath(context, loc_id, type_id, source_type_id);
  if (!path) {
    // A C++ class with several bases has no `base_id` to follow; take the path
    // that C++ finds instead, as the conversion being undone did.
    path = ComputeInheritancePath(context, loc_id, type_id, source_type_id);
  }
  CARBON_CHECK(path.has_value(),
               "only derived-to-base conversions can currently be undone");
  if (llvm::any_of(*path, [](const InheritanceEdge& edge) {
        return edge.converts_through_cpp_function();
      })) {
    // A conversion to a virtual base can't be undone. The only caller undoes
    // the conversion of a thunk's `self` for a Carbon override, so every C++
    // class on the path is a base of a Carbon class. A class with a virtual
    // base, direct or not, is final to Carbon, so this has been diagnosed.
    return SemIR::ErrorInst::InstId;
  }

  if (path->empty()) {
    // No-op conversion.
    return expr_id;
  }

  auto source_category = SemIR::GetExprCategory(context.sem_ir(), expr_id);
  switch (source_category) {
    case SemIR::ExprCategory::NotExpr:
    case SemIR::ExprCategory::Error:
    case SemIR::ExprCategory::Pattern:
    case SemIR::ExprCategory::ReprInitializing:
    case SemIR::ExprCategory::InPlaceInitializing:
    case SemIR::ExprCategory::Mixed:
    case SemIR::ExprCategory::Dependent:
    case SemIR::ExprCategory::RefTagged:
      CARBON_FATAL("Unsupported category {0} for base-to-derived conversion",
                   source_category);
    case SemIR::ExprCategory::EphemeralRef:
    case SemIR::ExprCategory::DurableRef:
      break;
    case SemIR::ExprCategory::Value:
      if (auto ref_expr_id = TryMakeValueAsRef(context, loc_id, expr_id);
          ref_expr_id.has_value()) {
        expr_id = ref_expr_id;
      } else {
        CARBON_FATAL("Types must have pointer value-representation");
      }
      break;
  }

  auto result_id = expr_id;
  for (auto edge : llvm::reverse(*path)) {
    result_id = AddInst<SemIR::EnclosingClassAccess>(
        context, loc_id,
        {.type_id = GetQualifiedType(context, edge.derived_type_id, quals),
         .element_id = result_id,
         .index = edge.index});
  }

  if (source_category == SemIR::ExprCategory::Value) {
    result_id = AddInst<SemIR::AcquireValue>(
        context, loc_id,
        {.type_id = GetQualifiedType(context, type_id, quals),
         .value_id = result_id});
  }
  return result_id;
}

}  // namespace Carbon::Check

// NOLINTEND(misc-no-recursion)
