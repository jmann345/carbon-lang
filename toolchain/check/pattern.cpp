// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/pattern.h"

#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/full_pattern_stack.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/return.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/inst_categories.h"

namespace Carbon::Check {

auto BeginExprRegionForPattern(Context& context) -> void {
  context.inst_block_stack().Push();
  // TODO: This allocates an InstBlockId even in the case where the pattern has
  // no associated expression. Find a way to avoid this.
  context.region_stack().PushRegion(context.inst_block_stack().PeekOrAdd());
}

static auto PopExprRegion(Context& context, SemIR::InstId result_id)
    -> SemIR::ExprRegionId {
  if (context.region_stack().PeekRegion().size() > 1) {
    // End the exit block with a branch to a successor block, whose contents
    // will be determined later.
    AddInst(context,
            SemIR::LocIdAndInst::NoLoc<SemIR::Branch>(
                {.target_id = context.inst_blocks().AddPlaceholder()}));
  } else {
    // This single-block region will be inserted as a SpliceBlock, so we don't
    // need control flow out of it.
  }
  auto block_id = context.inst_block_stack().Pop();
  CARBON_CHECK(block_id == context.region_stack().PeekRegion().back());

  // TODO: Is it possible to validate that this region is genuinely
  // single-entry, single-exit?
  return context.expr_regions().Add(
      {.block_ids = context.region_stack().PopRegion(),
       .result_id = result_id});
}

auto ConsumeExprRegionForPattern(Context& context, SemIR::InstId result_id)
    -> SemIR::ExprRegionId {
  auto region_id = PopExprRegion(context, result_id);
  // Push an empty, unreachable region so that we can later detect the region
  // has been consumed.
  context.region_stack().PushUnreachableRegion();
  return region_id;
}

auto EndEmptyExprRegionForPattern(Context& context) -> void {
  if (!context.region_stack().PeekRegion().empty()) {
    CARBON_CHECK(context.inst_block_stack().PeekCurrentBlockContents().empty());
    auto block_id = context.inst_block_stack().Pop();
    CARBON_CHECK(block_id == context.region_stack().PeekRegion().back());
    CARBON_CHECK(context.region_stack().PeekRegion().size() == 1);
  }
  context.region_stack().PopAndDiscardRegion();
}

auto EndExprRegionForPattern(Context& context, NodeStack& node_stack) -> void {
  auto [node_id, maybe_expr_id] =
      node_stack.PopWithNodeIdIf<Parse::NodeCategory::Expr>();
  if (maybe_expr_id) {
    // We formed an expression, not a pattern, so convert it to an expression
    // pattern now.
    //
    // An initializing expression, such as `2 + 3` inside a `match` tuple
    // case pattern (its prelude operator call returns through a return
    // slot), is converted to a value first, while the region is still open,
    // so the conversion insts land inside the region and the region's
    // result is a value. Splicing an initializing result would make the
    // `splice_block` at the use site itself an initializing expression,
    // which SemIR does not support: an initializer must carry a storage
    // argument (see `FindStorageArgForInitializer`). This mirrors the
    // invariant `FinishCasePattern` (handle_match.cpp) maintains for root
    // case expressions and `MatchCaseGuard` for guards; value-category
    // expressions, including the type expressions other pattern contexts
    // put here, are left exactly as they are.
    if (SemIR::IsInitializerCategory(
            SemIR::GetExprCategory(context.sem_ir(), *maybe_expr_id))) {
      *maybe_expr_id = ConvertToValueExpr(context, *maybe_expr_id);
    }
    // An expression pattern is supported only if its value is a constant
    // integer or `bool`, which can't refer to a temporary.
    AddAndDiscardPatternExprCleanups(context);
    auto expr_region_id = PopExprRegion(context, *maybe_expr_id);
    auto pattern_type_id =
        GetPatternType(context, context.insts().Get(*maybe_expr_id).type_id());
    node_stack.Push(node_id, AddInst<SemIR::ExprPattern>(
                                 context, node_id,
                                 {.type_id = pattern_type_id,
                                  .expr_region_id = expr_region_id}));
  } else {
    // The expression region should have been consumed when forming the pattern
    // instruction, so should now effectively be empty.
    EndEmptyExprRegionForPattern(context);
  }
}

auto MakeEmptyRegion(Context& context, SemIR::InstId result_id)
    -> SemIR::ExprRegionId {
  return context.expr_regions().Add(
      {.block_ids = {SemIR::InstBlockId::Empty}, .result_id = result_id});
}

auto AddBindingEntityName(Context& context, SemIR::NameId name_id,
                          SemIR::TypeInstId type_inst_id, SemIR::InstId form_id,
                          bool is_unused, BindingPhase phase)
    -> SemIR::EntityNameId {
  SemIR::EntityName entity_name = {
      .name_id = name_id,
      .parent_scope_id = context.scope_stack().PeekNameScopeId(),
      .is_unused = is_unused || name_id == SemIR::NameId::Underscore};
  // A checked let has its own entity but no generic argument position.
  if (phase == BindingPhase::Template || phase == BindingPhase::Symbolic) {
    entity_name.bind_index_value =
        context.scope_stack().AddCompileTimeBinding().index;
    entity_name.is_template = phase == BindingPhase::Template;
  }
  entity_name.form_id = form_id;
  entity_name.type_inst_id = type_inst_id;
  return context.entity_names().Add(entity_name);
}

auto AddBindingForPattern(Context& context, SemIR::LocId name_loc,
                          SemIR::AnyBindingPattern pattern,
                          SemIR::TypeId binding_type_id, SemIR::InstId value_id)
    -> SemIR::InstId {
  SemIR::InstKind bind_name_kind;
  switch (pattern.kind) {
    case SemIR::SymbolicBindingPattern::Kind: {
      const auto& name = context.entity_names().Get(pattern.entity_name_id);
      if (!name.bind_index().has_value()) {
        // Match the initializer before computing a checked let's constant.
        // The placeholder gives name lookup a stable ID in the meantime.
        CARBON_CHECK(!value_id.has_value());
        return AddPlaceholderInstInNoBlock(
            context, name_loc,
            SemIR::SymbolicBinding{.type_id = binding_type_id,
                                   .entity_name_id = pattern.entity_name_id,
                                   .value_id = SemIR::InstId::None});
      }
      bind_name_kind = SemIR::SymbolicBinding::Kind;
      break;
    }
    case SemIR::RefBindingPattern::Kind:
    case SemIR::ValueBindingPattern::Kind:
    case SemIR::WrapperBindingPattern::Kind:
      bind_name_kind = SemIR::WrapperBinding::Kind;
      break;
    default:
      CARBON_FATAL("pattern_kind {0} is not a binding pattern kind",
                   pattern.kind);
  }

  auto bind_id = AddInstInNoBlock(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), name_loc,
                   SemIR::AnyBinding{.kind = bind_name_kind,
                                     .type_id = binding_type_id,
                                     .entity_name_id = pattern.entity_name_id,
                                     .value_id = value_id}));

  if (pattern.kind == SemIR::SymbolicBindingPattern::Kind) {
    context.scope_stack().PushCompileTimeBinding(bind_id);
  }

  return bind_id;
}

auto AddBindingPattern(Context& context, SemIR::LocId name_loc,
                       SemIR::ExprRegionId type_region_id,
                       SemIR::TypeId expected_type_id,
                       SemIR::AnyBindingPattern pattern) -> BindingPatternInfo {
  auto binding_pattern_id =
      AddInst(context, SemIR::LocIdAndInst::RuntimeVerified(context.sem_ir(),
                                                            name_loc, pattern));
  auto bind_id =
      AddBindingForPattern(context, name_loc, pattern, expected_type_id,
                           /*value_id=*/SemIR::InstId::None);

  bool inserted =
      context.bind_name_map()
          .Insert(binding_pattern_id, {.bind_name_id = bind_id,
                                       .type_expr_region_id = type_region_id})
          .is_inserted();
  CARBON_CHECK(inserted);
  return {.pattern_id = binding_pattern_id, .bind_id = bind_id};
}

auto GetOrAddVarStorage(Context& context, SemIR::InstId var_pattern_id,
                        bool is_returned_var) -> SemIR::InstId {
  if (is_returned_var) {
    if (auto return_param_id =
            GetReturnedVarParam(context, GetCurrentFunctionForReturn(context));
        return_param_id.has_value()) {
      // The object is the result only if a `return var` returns it. If control
      // leaves the scope of the variable another way, it is destroyed like
      // any other variable. The cleanup names the return slot at the
      // declaration, so that it is located there. `return var` leaves it out
      // of its cleanups.
      auto pattern = context.insts().GetWithLocId(var_pattern_id);
      auto ref_id = AddInst(
          context,
          SemIR::LocIdAndInst::RuntimeVerified(
              context.sem_ir(), pattern.loc_id,
              SemIR::NameRef{
                  .type_id = context.insts().Get(return_param_id).type_id(),
                  .name_id = SemIR::NameId::ReturnSlot,
                  .value_id = return_param_id}));
      MaybeAddCleanupForInst(context, ref_id);
      return return_param_id;
    }
  }
  auto pattern = context.insts().GetWithLocId(var_pattern_id);

  return AddInstWithCleanup(
      context, pattern.loc_id,
      SemIR::VarStorage{.type_id = ExtractExpectedScrutineeType(
                            context.sem_ir(), pattern.inst.type_id()),
                        .pattern_id = var_pattern_id});
}

auto GetParamPatternKind(Context& context, SemIR::InstId param_inst_id)
    -> ParamPatternKind {
  auto param = context.insts().Get(
      context.constant_values().GetConstantInstId(param_inst_id));
  CARBON_KIND_SWITCH(param) {
    case SemIR::RefParamPattern::Kind:
      return ParamPatternKind::Ref;
    case SemIR::VarParamPattern::Kind:
      return ParamPatternKind::Var;
    case SemIR::ValueParamPattern::Kind:
      return ParamPatternKind::Value;
    case SemIR::ErrorInst::Kind:
      // For error recovery, treat errors as values.
      return ParamPatternKind::Value;
    default:
      CARBON_FATAL("Unexpected pattern kind: {0}", param);
  }
}

// Classify the full parameter pattern. `var x: T` is a VarParamPattern, but
// `x:? form(var T)` binds a VarPattern around a RefParamPattern. Looking at
// only the Call parameter would mistake the latter for a borrowed reference.
auto GetFullParamPatternKind(Context& context, SemIR::InstId pattern_id)
    -> std::optional<ParamPatternKind> {
  auto id = context.constant_values().GetConstantInstId(pattern_id);
  if (auto binding =
          context.insts().TryGetAsIfValid<SemIR::WrapperBindingPattern>(id)) {
    id = context.constant_values().GetConstantInstId(binding->subpattern_id);
  }
  if (!id.has_value()) {
    return std::nullopt;
  }
  auto pattern = context.insts().Get(id);
  if (pattern.Is<SemIR::AnyVarPattern>()) {
    return ParamPatternKind::Var;
  }
  if (pattern.Is<SemIR::RefParamPattern>() ||
      pattern.Is<SemIR::ValueParamPattern>()) {
    return GetParamPatternKind(context, id);
  }
  // In particular, a symbolic form can still be a SpliceInst.
  return std::nullopt;
}

// Finds `pattern_id` as an `InstT`. A pattern isn't constant if it has a
// default value that is converted at run time, its constant value is the error
// if a part of it has one, and that has no location. So this looks at the
// pattern as declared first. An imported pattern is found by its constant
// value.
template <typename InstT>
static auto TryGetPatternAs(Context& context, SemIR::InstId pattern_id)
    -> std::optional<InstT> {
  if (auto pattern = context.insts().TryGetAsIfValid<InstT>(pattern_id)) {
    return pattern;
  }
  return context.insts().TryGetAsIfValid<InstT>(
      context.constant_values().GetConstantInstId(pattern_id));
}

auto LookThroughDefaultValue(Context& context, SemIR::InstId pattern_id)
    -> SemIR::InstId {
  auto pattern =
      TryGetPatternAs<SemIR::DefaultValuePattern>(context, pattern_id);
  return pattern ? pattern->subpattern_id : pattern_id;
}

auto GetAggregatePatternElements(Context& context, SemIR::InstId pattern_id)
    -> SemIR::InstBlockId {
  if (auto tuple = TryGetPatternAs<SemIR::TuplePattern>(context, pattern_id)) {
    return tuple->elements_id;
  }
  if (auto structure =
          TryGetPatternAs<SemIR::StructPattern>(context, pattern_id)) {
    return structure->elements_id;
  }
  return SemIR::InstBlockId::None;
}

auto CountCallParams(Context& context, SemIR::InstId pattern_id) -> int {
  int count = 0;
  llvm::SmallVector<SemIR::InstId> worklist = {pattern_id};
  while (!worklist.empty()) {
    auto inner_id = LookThroughDefaultValue(context, worklist.pop_back_val());
    auto elements_id = GetAggregatePatternElements(context, inner_id);
    if (elements_id.has_value()) {
      llvm::append_range(worklist, context.inst_blocks().Get(elements_id));
    } else if (!TryGetPatternAs<SemIR::SymbolicBindingPattern>(context,
                                                               inner_id)) {
      ++count;
    }
  }
  return count;
}

auto AddParamPattern(Context& context, SemIR::LocId loc_id,
                     SemIR::NameId name_id,
                     SemIR::ExprRegionId type_expr_region_id,
                     SemIR::TypeId type_id, ParamPatternKind kind)
    -> SemIR::InstId {
  auto param_pattern_kind = [kind]() -> SemIR::InstKind {
    switch (kind) {
      case ParamPatternKind::Value:
        return SemIR::ValueParamPattern::Kind;
      case ParamPatternKind::Ref:
        return SemIR::RefParamPattern::Kind;
      case ParamPatternKind::Var:
        return SemIR::VarParamPattern::Kind;
    }
  }();

  // This pattern is synthesized rather than written in the source, so there is
  // no spelling to record for its type.
  auto entity_name_id =
      AddBindingEntityName(context, name_id,
                           /*type_inst_id=*/SemIR::TypeInstId::None,
                           /*form_id=*/SemIR::InstId::None,
                           /*is_unused=*/false,
                           /*phase=*/BindingPhase::Runtime);

  auto pattern_type_id = GetPatternType(context, type_id);
  if (kind == ParamPatternKind::Var) {
    auto pattern_id =
        AddBindingPattern(context, loc_id, type_expr_region_id, type_id,
                          {.kind = SemIR::RefBindingPattern::Kind,
                           .type_id = pattern_type_id,
                           .entity_name_id = entity_name_id,
                           .subpattern_id = SemIR::InstId::None});
    return AddInst(context, SemIR::LocIdAndInst::RuntimeVerified(
                                context.sem_ir(), loc_id,
                                SemIR::VarParamPattern{
                                    .type_id = pattern_type_id,
                                    .subpattern_id = pattern_id.pattern_id}));
  } else {
    auto pattern_id = AddInst(
        context, SemIR::LocIdAndInst::RuntimeVerified(
                     context.sem_ir(), loc_id,
                     SemIR::AnyLeafParamPattern{.kind = param_pattern_kind,
                                                .type_id = pattern_type_id,
                                                .pretty_name_id = name_id}));

    return AddBindingPattern(context, loc_id, type_expr_region_id, type_id,
                             {.kind = SemIR::WrapperBindingPattern::Kind,
                              .type_id = GetPatternType(context, type_id),
                              .entity_name_id = entity_name_id,
                              .subpattern_id = pattern_id})
        .pattern_id;
  }
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::FormParamPatternAction action) -> SemIR::InstId {
  auto form_inst = context.insts().Get(
      context.constant_values().GetConstantInstId(action.form_id));
  auto type_id =
      GetPatternType(context, GetTypeComponent(context, action.form_id));
  CARBON_KIND_SWITCH(form_inst) {
    case SemIR::InitForm::Kind: {
      // As for a `var` binding, the object can't have an abstract type.
      auto [unqual_type_id, quals] =
          context.types().GetUnqualifiedTypeAndQualifiers(
              GetTypeComponent(context, action.form_id));
      if (auto class_type =
              context.types().TryGetAs<SemIR::ClassType>(unqual_type_id);
          class_type && !quals.HasAnyOf(SemIR::TypeQualifiers::Partial) &&
          context.classes().Get(class_type->class_id).inheritance_kind ==
              SemIR::Class::InheritanceKind::Abstract) {
        DiagnoseAbstractClass(
            context, class_type->class_id,
            /*direct_use=*/true, [&] {
              CARBON_DIAGNOSTIC(AbstractTypeInVarForm, Error,
                                "binding pattern has abstract type {0} in "
                                "`var` form",
                                SemIR::TypeId);
              return context.emitter().Build(loc_id, AbstractTypeInVarForm,
                                             unqual_type_id);
            });
        return SemIR::ErrorInst::InstId;
      }
      auto ref_param_pattern_id = AddInst(
          context,
          SemIR::LocIdAndInst::RuntimeVerified(
              context.sem_ir(), loc_id,
              SemIR::RefParamPattern{.type_id = type_id,
                                     .pretty_name_id = action.pretty_name_id}));
      return AddInst(context, SemIR::LocIdAndInst::RuntimeVerified(
                                  context.sem_ir(), loc_id,
                                  SemIR::VarPattern{
                                      .type_id = type_id,
                                      .subpattern_id = ref_param_pattern_id}));
    }
    case SemIR::RefForm::Kind: {
      return AddInst(
          context,
          SemIR::LocIdAndInst::RuntimeVerified(
              context.sem_ir(), loc_id,
              SemIR::RefParamPattern{.type_id = type_id,
                                     .pretty_name_id = action.pretty_name_id}));
    }
    case SemIR::ValueForm::Kind: {
      return AddInst(context,
                     SemIR::LocIdAndInst::RuntimeVerified(
                         context.sem_ir(), loc_id,
                         SemIR::ValueParamPattern{
                             .type_id = type_id,
                             .pretty_name_id = action.pretty_name_id}));
    }
    case SemIR::ErrorInst::Kind: {
      return SemIR::ErrorInst::InstId;
    }
    default:
      CARBON_FATAL("Unexpected param pattern form: {0}", form_inst);
  }
}

// TODO: can we share code with FormParamPatternAction?
auto PerformAction(Context& context, SemIR::LocId /*loc_id*/,
                   SemIR::OutFormParamPatternAction action) -> SemIR::InstId {
  auto form_inst = context.insts().Get(
      context.constant_values().GetConstantInstId(action.form_id));
  auto type_id =
      GetPatternType(context, GetTypeComponent(context, action.form_id));
  CARBON_KIND_SWITCH(form_inst) {
    case SemIR::ValueForm::Kind: {
      return AddInst<SemIR::ValueReturnPattern>(
          context, SemIR::LocId(action.form_id), {.type_id = type_id});
    }
    case SemIR::RefForm::Kind: {
      return AddInst<SemIR::RefReturnPattern>(
          context, SemIR::LocId(action.form_id), {.type_id = type_id});
    }
    case CARBON_KIND(SemIR::InitForm _): {
      return AddInst<SemIR::OutParamPattern>(
          context, SemIR::LocId(action.form_id),
          {.type_id = type_id, .pretty_name_id = SemIR::NameId::ReturnSlot});
    }
    case SemIR::ErrorInst::Kind: {
      return SemIR::ErrorInst::InstId;
    }
    default:
      CARBON_FATAL("unexpected inst kind: {0}", form_inst);
  }
}

auto ExtractParameterDefault(Context& context,
                             SemIR::InstId param_pattern_inst_id)
    -> SemIR::ConstantId {
  auto pattern_id =
      context.constant_values().GetConstantInstId(param_pattern_inst_id);
  while (pattern_id.has_value()) {
    CARBON_KIND_SWITCH(context.insts().Get(pattern_id)) {
      case CARBON_KIND(SemIR::DefaultValuePattern inst): {
        return context.constant_values().Get(inst.value_id);
      }
      case CARBON_KIND_ANY(SemIR::AnyBindingPattern, inst): {
        pattern_id = inst.subpattern_id;
        break;
      }
      default: {
        return SemIR::ConstantId::None;
      }
    }
  }
  return SemIR::ConstantId::None;
}

// Gives each binding of the current full-pattern whose type is `auto` the type
// of the declaration's initializer (docs/design/README.md, "`auto`"). Only a
// binding that is the whole pattern, or the whole subpattern of a `var`, is
// supported. Returns false if checking can't continue.
auto ResolveAutoBindings(Context& context, Parse::NodeId node_id,
                         SemIR::InstId pattern_id, SemIR::InstId init_id)
    -> bool {
  auto auto_binding_ids = context.full_pattern_stack().PeekAutoBindings();
  if (auto_binding_ids.empty() || pattern_id == SemIR::ErrorInst::InstId) {
    return true;
  }
  auto var_pattern_id = SemIR::InstId::None;
  auto leaf_id = pattern_id;
  if (auto var_pattern = context.insts().TryGetAs<SemIR::VarPattern>(leaf_id)) {
    var_pattern_id = leaf_id;
    leaf_id = var_pattern->subpattern_id;
  }
  if (auto_binding_ids.size() != 1 || auto_binding_ids.front() != leaf_id) {
    return context.TODO(node_id,
                        "`auto` as the type of a binding that is not the whole "
                        "pattern of the declaration");
  }
  auto type_id = init_id.has_value() && init_id != SemIR::ErrorInst::InstId
                     ? context.insts().Get(init_id).type_id()
                     : SemIR::ErrorInst::TypeId;
  auto binding_pattern = context.insts().Get(leaf_id);
  auto entity_name_id =
      context.insts().GetAs<SemIR::AnyBindingPattern>(leaf_id).entity_name_id;
  auto loc_id = context.insts().GetLocIdForDesugaring(leaf_id);
  if (type_id != SemIR::ErrorInst::TypeId) {
    auto incomplete_diagnoser = [&] {
      CARBON_DIAGNOSTIC(IncompleteTypeInAutoBinding, Error,
                        "binding with type `auto` has incomplete type {0} "
                        "from its initializer",
                        SemIR::TypeId);
      return context.emitter().Build(loc_id, IncompleteTypeInAutoBinding,
                                     type_id);
    };
    auto abstract_diagnoser = [&] {
      CARBON_DIAGNOSTIC(AbstractTypeInAutoVarBinding, Error,
                        "binding with type `auto` in `var` pattern has "
                        "abstract type {0} from its initializer",
                        SemIR::TypeId);
      return context.emitter().Build(loc_id, AbstractTypeInAutoVarBinding,
                                     type_id);
    };
    bool complete =
        var_pattern_id.has_value()
            ? RequireConcreteType(context, type_id, loc_id,
                                  incomplete_diagnoser, abstract_diagnoser)
            : RequireCompleteType(context, type_id, loc_id,
                                  incomplete_diagnoser);
    if (!complete) {
      type_id = SemIR::ErrorInst::TypeId;
    }
  }

  // Replace `auto` in the binding pattern, the binding, its entity name and,
  // for a `var`, the `var` pattern and its storage. None of them has been used
  // yet: the initializer can't name the binding.
  auto pattern_type_id = GetPatternType(context, type_id);
  binding_pattern.SetType(pattern_type_id);
  ReplaceInstBeforeConstantUse(context, leaf_id, binding_pattern);
  if (entity_name_id.has_value()) {
    context.entity_names().Get(entity_name_id).type_inst_id =
        context.types().GetTypeInstId(type_id);
  }
  if (auto bind_name = context.bind_name_map().Lookup(leaf_id)) {
    auto bind_id = bind_name.value().bind_name_id;
    auto bind = context.insts().Get(bind_id);
    bind.SetType(type_id);
    ReplaceInstBeforeConstantUse(context, bind_id, bind);
  }
  if (var_pattern_id.has_value()) {
    auto var_pattern = context.insts().Get(var_pattern_id);
    var_pattern.SetType(pattern_type_id);
    ReplaceInstBeforeConstantUse(context, var_pattern_id, var_pattern);
    for (const auto& var_info :
         context.full_pattern_stack().PeekUninitializedVars()) {
      if (var_info.pattern_id == var_pattern_id) {
        auto storage = context.insts().Get(var_info.storage_id);
        storage.SetType(type_id);
        ReplaceInstBeforeConstantUse(context, var_info.storage_id, storage);
      }
    }
  }
  return true;
}

}  // namespace Carbon::Check
