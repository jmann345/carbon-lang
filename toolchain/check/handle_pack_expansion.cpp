// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/pending_block.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

using PackExpansionScope = Context::PackExpansionScope;

// Returns the kind of pack expansion that a `...` starts. Each pattern-list
// and expression-list comma moves the preceding element off the node stack
// (`ParamAndArgRefsStack::ApplyComma`), so a `...` that begins a list element
// directly follows the list's start node; any other `...` begins a statement.
static auto GetPackExpansionKind(Context& context) -> PackExpansionScope::Kind {
  switch (context.node_stack().PeekNodeKind()) {
    case Parse::NodeKind::ExplicitParamListStart:
    case Parse::NodeKind::ImplicitParamListStart:
    case Parse::NodeKind::TuplePatternStart:
      return PackExpansionScope::Kind::Pattern;
    case Parse::NodeKind::CallExprStart:
    case Parse::NodeKind::TupleLiteralStart:
      return PackExpansionScope::Kind::Expr;
    default:
      return PackExpansionScope::Kind::Statement;
  }
}

// Diagnoses a pack expansion that starts at `node_id` inside another: "A pack
// expansion or `...expand` expression cannot contain another pack expansion"
// (docs/design/variadics.md, "Pack expansions").
static auto DiagnoseNestedPackExpansion(Context& context, Parse::NodeId node_id)
    -> void {
  CARBON_DIAGNOSTIC(NestedPackExpansion, Error,
                    "pack expansion cannot contain another pack expansion");
  CARBON_DIAGNOSTIC_LABEL(EnclosingPackExpansion,
                          "enclosing pack expansion is here");
  context.emitter()
      .Build(node_id, NestedPackExpansion)
      .Attach(context.pack_expansion_stack().back().start_node_id,
              EnclosingPackExpansion)
      .Emit();
}

auto HandleParseNode(Context& context, Parse::PackExpansionStartId node_id)
    -> bool {
  // "A pack expansion or `...expand` expression cannot contain another pack
  // expansion" (docs/design/variadics.md, "Pack expansions").
  if (!context.pack_expansion_stack().empty()) {
    DiagnoseNestedPackExpansion(context, node_id);
    return false;
  }

  PackExpansionScope scope = {.kind = GetPackExpansionKind(context),
                              .start_node_id = node_id};
  switch (scope.kind) {
    case PackExpansionScope::Kind::Pattern: {
      // A pack expansion pattern is supported directly in a function's explicit
      // parameter list and in an implicit parameter list ("An implicit
      // parameter list element of the form `...` pattern",
      // docs/design/variadics.md, "Pack expansions").
      bool in_explicit_list = context.node_stack().PeekIs(
                                  Parse::NodeKind::ExplicitParamListStart) &&
                              context.full_pattern_stack().CurrentKind() ==
                                  FullPatternStack::Kind::ExplicitParamList;
      bool in_implicit_list = context.node_stack().PeekIs(
                                  Parse::NodeKind::ImplicitParamListStart) &&
                              context.full_pattern_stack().CurrentKind() ==
                                  FullPatternStack::Kind::ImplicitParamList;
      // It is also supported as the one element of the whole tuple pattern of a
      // `let`, whose binding's type names a pack of an enclosing generic, so
      // that the expansion has "fixed arity" (docs/design/variadics.md,
      // "Typechecking patterns").
      bool in_let =
          context.node_stack().PeekIs(Parse::NodeKind::TuplePatternStart) &&
          context.node_stack().PeekNextIs(Parse::NodeKind::LetIntroducer) &&
          context.full_pattern_stack().CurrentKind() ==
              FullPatternStack::Kind::NameBindingDecl &&
          context.param_and_arg_refs_stack().PeekCurrentBlockContents().empty();
      if (!in_explicit_list && !in_implicit_list && !in_let) {
        return context.TODO(node_id,
                            "pack expansion pattern in a pattern other than a "
                            "parameter list or let");
      }
      // A choice alternative's parameter list is an explicit parameter list
      // too, checked in the alternative's own scope
      // (`ScopeStack::PushForChoiceAlternative`, the choice's `ClassDecl` with
      // no name scope), but an alternative's parameters are its payload's
      // fields, which a pack cannot be yet.
      // TODO: Support a pack expansion pattern in a choice alternative's
      // parameter list, or diagnose it as the design decides.
      if (auto scope_inst_id = context.scope_stack().PeekInstId();
          scope_inst_id.has_value() &&
          context.insts().Is<SemIR::ClassDecl>(scope_inst_id) &&
          !context.scope_stack().PeekNameScopeId().has_value()) {
        return context.TODO(node_id,
                            "pack expansion pattern in a choice "
                            "alternative's parameter list");
      }
      // An interface's function is matched by the functions of its impls, and
      // the thunk that adapts one to the other does not clone a pack expansion
      // pattern yet. A `let` is no function's parameter list, and a `let` at
      // file scope has no declaration name on the stack.
      if (!in_let && context.name_scopes().InstIs<SemIR::InterfaceWithSelfDecl>(
                         context.decl_name_stack().PeekParentScopeId())) {
        return context.TODO(node_id,
                            "pack expansion pattern in an interface function");
      }
      // "A tuple pattern can contain no more than one subpattern of the form
      // `...` operand" (docs/design/variadics.md, "Pattern matching"). Each
      // comma has moved the list's earlier elements to the refs stack.
      for (auto param_id :
           context.param_and_arg_refs_stack().PeekCurrentBlockContents()) {
        // The design does not say how default values beside a pack bind;
        // handle_pattern_list.cpp diagnoses a default after the pack, or on it.
        if (context.insts().Is<SemIR::DefaultValuePattern>(param_id)) {
          return context.TODO(node_id,
                              "default value in a parameter list with a pack "
                              "expansion pattern");
        }
        if (context.insts().Is<SemIR::PackExpansionPattern>(param_id)) {
          // That rule is the tuple pattern's, and an implicit parameter list is
          // not one: the design's TupleConcat declares
          // `[... each T1: type, ... each T2: type]` (docs/design/variadics.md,
          // "Additional examples"), packs of independent arities, which are not
          // implemented.
          if (in_implicit_list) {
            return context.TODO(node_id,
                                "more than one pack expansion pattern in an "
                                "implicit parameter list");
          }
          CARBON_DIAGNOSTIC(MultiplePackExpansionPatterns, Error,
                            "parameter list can contain at most one pack "
                            "expansion pattern");
          CARBON_DIAGNOSTIC_LABEL(PreviousPackExpansionPattern,
                                  "previous pack expansion pattern is here");
          context.emitter()
              .Build(node_id, MultiplePackExpansionPatterns)
              .Attach(param_id, PreviousPackExpansionPattern)
              .Emit();
          return false;
        }
      }
      // The arity of the pack, a deduced parameter of the enclosing full
      // pattern, is added by the operand's each-name binding, once its type
      // shows whether it is an arity coercion (docs/design/variadics.md,
      // "Explicit deduced arities").
      break;
    }
    case PackExpansionScope::Kind::Statement:
    case PackExpansionScope::Kind::Expr: {
      // The body is checked once, into its own block, which lowering runs
      // once per element (docs/design/variadics.md, "Iterative typechecking
      // of pack expansions" and "Execution Semantics").
      context.inst_block_stack().Push();
      scope.body_block_id = context.inst_block_stack().PeekOrAdd();
      scope.cleanup_depth = context.scope_stack().cleanup_scope_depth();
      // The blocks that a statement's control flow adds are the body's region,
      // not the function's, and lowering runs the whole region once per
      // element.
      if (scope.kind == PackExpansionScope::Kind::Statement) {
        context.region_stack().PushRegion(scope.body_block_id);
      }
      break;
    }
  }
  context.pack_expansion_stack().push_back(scope);
  context.node_stack().Push(node_id);
  return true;
}

// Marks the innermost statement or expression pack expansion as invalid after
// one of its each-names is diagnosed, so that its end is not diagnosed again.
static auto InvalidateInnermostPackExpansion(Context& context) -> void {
  auto& stack = context.pack_expansion_stack();
  if (!stack.empty() &&
      stack.back().kind != PackExpansionScope::Kind::Pattern) {
    stack.back().arity_id = SemIR::ErrorInst::InstId;
  }
}

// Finishes the body of a statement or expression pack expansion, popping its
// block, or, when `body_is_region`, the last block of its region. Returns
// `nullopt` after diagnosing a body that is not supported yet, which ends
// checking, or `InstBlockId::None` after diagnosing an invalid body, which the
// caller recovers from.
static auto FinishPackExpansionBody(Context& context, Parse::NodeId node_id,
                                    const PackExpansionScope& scope,
                                    bool body_is_region = false)
    -> std::optional<SemIR::InstBlockId> {
  // The body runs as one straight-line block per element, so control flow
  // inside it, which would add blocks to the function, is not supported yet,
  // except for the body of an `if` statement, whose blocks are the expansion's
  // region.
  if (!body_is_region &&
      (!context.inst_block_stack().is_current_block_reachable() ||
       context.inst_block_stack().PeekOrAdd() != scope.body_block_id)) {
    context.TODO(node_id, "control flow in a pack expansion");
    return std::nullopt;
  }
  // A statement has already emitted its cleanups in the body. A temporary
  // still pending here would have to outlive the expansion element.
  if (context.scope_stack().cleanup_scope_depth() != scope.cleanup_depth) {
    context.TODO(node_id, "pack expansion element that needs a cleanup");
    return std::nullopt;
  }
  context.inst_block_stack().Pop();
  auto body_block_id = scope.body_block_id;
  if (scope.arity_id == SemIR::ErrorInst::InstId) {
    // An each-name in the body was diagnosed.
    return SemIR::InstBlockId::None;
  }

  // "If an expansion contains no each-names, it must be a pattern, or an
  // expression in the type position of a binding pattern"
  // (docs/design/variadics.md, "Pack expansions").
  if (!scope.arity_id.has_value()) {
    // Such an expression, as in `t: (... i32)`, takes its arity from the
    // scrutinee, which is not implemented.
    auto& node_stack = context.node_stack();
    if (scope.kind == PackExpansionScope::Kind::Expr &&
        node_stack.PeekIs(Parse::NodeKind::TupleLiteralStart) &&
        node_stack.size() >= 2 &&
        (node_stack.PeekNextIs(Parse::NodeKind::BindingPatternTypeStart) ||
         node_stack.PeekNextIs(
             Parse::NodeKind::CompileTimeBindingPatternTypeStart))) {
      context.TODO(node_stack.PeekNodeId(),
                   "pack expansion without an each-name in a binding's type");
      return std::nullopt;
    }
    CARBON_DIAGNOSTIC(PackExpansionWithoutEachName, Error,
                      "pack expansion does not use any each-name");
    context.emitter().Emit(scope.start_node_id, PackExpansionWithoutEachName);
    return SemIR::InstBlockId::None;
  }
  return body_block_id;
}

// Returns whether the `if` statement `if_id`, the body of a statement
// expansion, holds only expression statements, `if` statements and `return`
// statements, whose blocks the expansion's region holds. A declaration would
// introduce a name, and so storage, per element, and a loop, `break`,
// `continue` or `match` is control flow that the region does not model yet.
static auto IsExpandableIfStatement(Context& context, Parse::NodeId if_id)
    -> bool {
  for (auto node_id : context.parse_tree_and_subtrees().postorder(if_id)) {
    auto kind = context.parse_tree().node_kind(node_id);
    switch (kind) {
      case Parse::NodeKind::ExprStatement:
      case Parse::NodeKind::IfStatement:
      case Parse::NodeKind::ReturnStatement:
        break;
      case Parse::NodeKind::PatternConditionIntroducer:
        // `if (let pattern = expr)` declares the pattern's names.
        return false;
      default:
        if (kind.category().HasAnyOf(Parse::NodeCategory::Decl |
                                     Parse::NodeCategory::Statement)) {
          return false;
        }
        break;
    }
  }
  return true;
}

// Adds the `PackExpansionStatement` that runs `body_block_id` once per element
// of the packs that `scope` expands.
static auto AddPackExpansionStatement(Context& context, Parse::NodeId node_id,
                                      const PackExpansionScope& scope,
                                      SemIR::InstBlockId body_block_id)
    -> void {
  // The arity of an expansion over a pack of an enclosing generic, such as a
  // variadic impl's pack in one of the impl's functions, is a binding of that
  // generic. It is referred to by a `specific_constant` of the enclosing
  // generic's self specific, as upstream refers to a name from an enclosing
  // generic, so that each specific of this generic gives it a value.
  auto arity_id = scope.arity_id;
  if (auto const_id = context.constant_values().GetAttached(arity_id);
      const_id.is_symbolic() && !context.generic_region_stack().Empty()) {
    auto generic_id =
        context.constant_values().GetSymbolicConstant(const_id).generic_id;
    if (generic_id.has_value() &&
        generic_id !=
            context.generic_region_stack().PeekPendingGeneric().generic_id) {
      arity_id =
          WrapInstForSpecific(context, node_id, arity_id,
                              context.generics().GetSelfSpecific(generic_id))
              .inst_id;
    }
  }
  AddInst<SemIR::PackExpansionStatement>(
      context, node_id, {.arity_id = arity_id, .body_block_id = body_block_id});
}

auto HandleParseNode(Context& context, Parse::PackExpansionStatementId node_id)
    -> bool {
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::PackExpansionStart>();
  auto scope = context.pack_expansion_stack().pop_back_val();
  CARBON_CHECK(scope.kind == PackExpansionScope::Kind::Statement);
  // Lowering finds the blocks of the body's region through their branches.
  context.region_stack().PopAndDiscardRegion();

  // Only an expression statement and an `if` statement whose branches hold
  // expression, `if` and `return` statements can be expanded yet.
  auto statement = context.parse_tree_and_subtrees()
                       .ExtractAs<Parse::PackExpansionStatement>(node_id);
  auto body_kind = statement ? context.parse_tree().node_kind(statement->body)
                             : Parse::NodeKind::InvalidParse;
  bool body_is_if = body_kind == Parse::NodeKind::IfStatement;
  if (body_kind != Parse::NodeKind::ExprStatement &&
      !(body_is_if && IsExpandableIfStatement(context, statement->body))) {
    return context.TODO(node_id,
                        "pack expansion of a statement other than an "
                        "expression or if statement");
  }
  // The `if` statement's resumption block, unless every branch returns, ends
  // the iteration: the statement is "evaluated by executing _statement_ N
  // times, with `$I` ranging from 0 to N - 1" (docs/design/variadics.md,
  // "Execution Semantics").
  if (body_is_if && IsCurrentPositionReachable(context)) {
    AddInst<SemIR::PackExpansionNext>(context, node_id, {});
  }

  auto body_block_id =
      FinishPackExpansionBody(context, node_id, scope, body_is_if);
  if (!body_block_id) {
    return false;
  }
  if (!body_block_id->has_value()) {
    return true;
  }
  AddPackExpansionStatement(context, node_id, scope, *body_block_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::PackExpansionExprId node_id)
    -> bool {
  auto result_id = context.node_stack().PopExpr();
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::PackExpansionStart>();
  auto& stack = context.pack_expansion_stack();
  CARBON_CHECK(stack.back().kind == PackExpansionScope::Kind::Expr);
  bool in_tuple_literal =
      context.node_stack().PeekIs(Parse::NodeKind::TupleLiteralStart);

  // `... each T` for a compile-time pack `T` is a segment whose elements are
  // `T`'s: its value is the pack `T` itself, as in the tuple type
  // `(... each T)` (docs/design/variadics.md, "Tuples, packs, segments, and
  // shapes").
  if (auto element = context.insts().TryGetAs<SemIR::PackElement>(result_id)) {
    auto pack_const_id = context.constant_values().Get(element->pack_id);
    if (pack_const_id.is_constant() &&
        context.types().Is<SemIR::PackType>(
            context.insts().Get(element->pack_id).type_id())) {
      // In a call's argument list the segment would be one argument, and the
      // call would convert the whole pack to the parameter's element type.
      if (!in_tuple_literal) {
        return context.TODO(stack.back().start_node_id,
                            "pack expansion of a compile-time pack in a "
                            "call's argument list");
      }
      auto scope = stack.pop_back_val();
      if (!FinishPackExpansionBody(context, node_id, scope)) {
        return false;
      }
      context.node_stack().Push(
          node_id, context.constant_values().GetInstId(pack_const_id));
      return true;
    }
    // So is `... each x` for a run-time pack `x` in a tuple literal, "a series
    // of comma-separated tuple elements" (docs/design/variadics.md, "Pack
    // expansion expressions and statements"): `(... each x)` is the tuple of
    // one segment whose elements are `x`'s, and no element is copied to form
    // it. The name reference is formed again outside the body, which is not
    // evaluated.
    auto pack_ref = context.insts().TryGetAs<SemIR::NameRef>(element->pack_id);
    if (in_tuple_literal && pack_ref &&
        context.types().Is<SemIR::PackType>(pack_ref->type_id)) {
      auto scope = stack.pop_back_val();
      auto body_block_id = FinishPackExpansionBody(context, node_id, scope);
      if (!body_block_id) {
        return false;
      }
      context.node_stack().Push(
          node_id,
          body_block_id->has_value()
              ? AddInst(context, SemIR::LocId(element->pack_id), *pack_ref)
              : SemIR::ErrorInst::InstId);
      return true;
    }
  }

  // An initializing element of a tuple literal would initialize its element of
  // the tuple in place, once per element, which is not implemented; converting
  // it to a value first would copy each element twice.
  if (in_tuple_literal && SemIR::IsInitializerCategory(SemIR::GetExprCategory(
                              context.sem_ir(), result_id))) {
    return context.TODO(stack.back().start_node_id,
                        "pack expansion of initializing expressions in a "
                        "tuple literal");
  }

  // Each iteration's element is a value: a pack holds its elements' values. The
  // conversion is part of the body, so that an element whose value needs a
  // temporary gets one per iteration.
  if (context.insts().Get(result_id).type_id() != SemIR::ErrorInst::TypeId) {
    result_id = ConvertToValueExpr(context, result_id);
  }
  auto scope = stack.pop_back_val();

  auto body_block_id = FinishPackExpansionBody(context, node_id, scope);
  if (!body_block_id) {
    return false;
  }
  auto result_type_id = context.insts().Get(result_id).type_id();
  if (!body_block_id->has_value() ||
      result_type_id == SemIR::ErrorInst::TypeId) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }

  // "The type of a pack expansion expression or pattern is `...B`, where `B`
  // is the type of its body" (docs/design/variadics.md, "Typing and shaping
  // rules"): a pack of the body's type, with the arity of its each-names.
  auto pack_type_id = GetPackTypeForElementType(
      context, context.types().GetTypeInstId(result_type_id), scope.arity_id);
  // Lowering reads the pack type's value representation in every specific, so
  // each specific's pack type must be complete, even when nothing else requires
  // it, as when the call converts the elements to another type. For a symbolic
  // type, `RequireCompleteType` records that requirement in the generic.
  // Forming a value does not require every type complete (an incomplete facet
  // type, such as a forward-declared interface's, is not diagnosed), so the
  // element type can be incomplete here.
  if (!RequireCompleteType(context, pack_type_id, node_id, [&] {
        CARBON_DIAGNOSTIC(IncompleteTypeInPackExpansion, Error,
                          "forming a pack of incomplete type {0}",
                          SemIR::TypeId);
        return context.emitter().Build(node_id, IncompleteTypeInPackExpansion,
                                       result_type_id);
      })) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }

  // "`...` in a tuple literal behaves like a series of comma-separated tuple
  // elements" (docs/design/variadics.md, "Pack expansion expressions and
  // statements"), so the expansion is evaluated here, where it is written,
  // before the arguments that follow it.
  context.node_stack().Push(node_id, AddInst<SemIR::PackExpansionExpr>(
                                         context, node_id,
                                         {.type_id = pack_type_id,
                                          .body_block_id = *body_block_id,
                                          .result_id = result_id}));
  return true;
}

auto HandleParseNode(Context& context, Parse::PackExpansionPatternId node_id)
    -> bool {
  auto subpattern_id = context.node_stack().PopPattern();
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::PackExpansionStart>();
  auto scope = context.pack_expansion_stack().pop_back_val();
  CARBON_CHECK(scope.kind == PackExpansionScope::Kind::Pattern);

  if (subpattern_id == SemIR::ErrorInst::InstId) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  // The operand of a pack expansion pattern is a single each-name binding, such
  // as `... each x: i64`.
  if (scope.each_binding_pattern_id != subpattern_id) {
    return context.TODO(node_id,
                        "pack expansion pattern whose operand is not an "
                        "each-name binding");
  }

  // The scrutinee of the pattern is the run of arguments that it matches, of
  // type `«E; N»` for the element type `E` and the deduced arity `N`
  // (docs/design/variadics.md, "Explicit deduced arities"), or of type
  // `⟬each T⟭` when the operand's type is the each-name `each T`.
  auto pack_type_id = scope.pack_type_id;
  context.node_stack().Push(
      node_id, AddInst<SemIR::PackExpansionPattern>(
                   context, node_id,
                   {.type_id = GetPatternType(context, pack_type_id),
                    .subpattern_id = subpattern_id,
                    .arity_pattern_id = scope.arity_pattern_id}));
  return true;
}

auto HandleParseNode(Context& context, Parse::EachBindingNameId node_id)
    -> bool {
  // The enclosing binding pattern handles the each-name.
  context.node_stack().Push(node_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::EachNameExprId node_id) -> bool {
  auto [name_node_id, name_id] = context.node_stack().PopNameWithNodeId();
  auto lookup = LookupUnqualifiedName(context, name_node_id, name_id);
  auto pack_id = lookup.scope_result.target_inst_id();
  if (pack_id == SemIR::ErrorInst::InstId) {
    InvalidateInnermostPackExpansion(context);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }

  // "An each-name consists of the keyword `each` followed by the name of a
  // pack, and can only occur inside a pack expansion" (docs/design/
  // variadics.md, "Packs and each-names").
  auto arity = context.pack_binding_arities().Lookup(pack_id);
  if (!arity) {
    CARBON_DIAGNOSTIC(EachNameNotPack, Error, "`each {0}` does not name a pack",
                      SemIR::NameId);
    context.emitter().Emit(node_id, EachNameNotPack, name_id);
    InvalidateInnermostPackExpansion(context);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  auto& stack = context.pack_expansion_stack();
  // "The binding pattern's type expression may contain an each-name"
  // (docs/design/variadics.md, "Pack expansion patterns"): an each-name in a
  // pattern expansion is in the type of the binding it declares.
  bool in_pattern =
      !stack.empty() && stack.back().kind == PackExpansionScope::Kind::Pattern;
  if (stack.empty()) {
    CARBON_DIAGNOSTIC(EachNameOutsidePackExpansion, Error,
                      "each-name `each {0}` is not inside a pack expansion",
                      SemIR::NameId);
    context.emitter().Emit(node_id, EachNameOutsidePackExpansion, name_id);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }

  // "All each-names in a given expansion must refer to packs with the same
  // arity" (docs/design/variadics.md, "Pack expansions"). A function has at
  // most one pack, so this only fails for an each-name of an enclosing
  // function's pack.
  auto& scope = stack.back();
  if (in_pattern) {
    // The pattern's arity is the pack's, set by its binding, which reads
    // `arity_id` to tell whether its type names a pack.
    scope.arity_id = arity.value();
  } else if (!scope.arity_id.has_value()) {
    scope.arity_id = arity.value();
  } else if (scope.arity_id != arity.value() &&
             scope.arity_id != SemIR::ErrorInst::InstId) {
    return context.TODO(node_id,
                        "pack expansion over packs of different arities");
  }

  // On each iteration, `each x` is the element of the pack `x` at the pack
  // index (docs/design/variadics.md, "Execution Semantics": "An each-name
  // evaluates to the `$I`th value of the pack it refers to"), a value of the
  // pack's element type.
  auto pack_ref_id =
      BuildNameRef(context, node_id, name_id, pack_id, lookup.specific_id);
  auto pack_type = context.types().TryGetAs<SemIR::PackType>(
      context.insts().Get(pack_ref_id).type_id());
  if (!pack_type) {
    // The pack's element type was invalid, which was diagnosed.
    InvalidateInnermostPackExpansion(context);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  auto index_id = AddInst<SemIR::PackIndex>(
      context, node_id,
      {.type_id =
           GetSingletonType(context, SemIR::IntLiteralType::TypeInstId)});
  // For a pack of different types, the element's type is the each-name of the
  // pack of types, which depends on the pack index.
  auto element_type_id = GetPackElementType(context, node_id, *pack_type);
  context.node_stack().Push(
      node_id, AddInst<SemIR::PackElement>(context, node_id,
                                           {.type_id = element_type_id,
                                            .pack_id = pack_ref_id,
                                            .index_id = index_id}));
  return true;
}

auto HandleParseNode(Context& context, Parse::PrefixOperatorExpandId node_id)
    -> bool {
  return context.TODO(node_id, "HandlePrefixOperatorExpand");
}

// Starts `...and` or `...or` (docs/design/variadics.md, "Execution
// Semantics"): a `bool` variable `$R` starts as `true` for `...and` and
// `false` for `...or`, and each element evaluates the operand into `$R` only
// while `$R` keeps that value, which is the design's early termination. The
// element's body is the expansion's region: a branch on `$R` to the operand,
// and a resumption block that ends the element.
static auto HandlePackExpansionReduceStart(Context& context,
                                           Parse::NodeId node_id, bool is_or)
    -> bool {
  if (!context.pack_expansion_stack().empty()) {
    DiagnoseNestedPackExpansion(context, node_id);
    return false;
  }
  if (!context.scope_stack().IsInFunctionScope()) {
    return context.TODO(node_id, "`...and` or `...or` outside a function");
  }

  auto bool_type_id = GetSingletonType(context, SemIR::BoolType::TypeInstId);
  PendingBlock storage_block(&context);
  auto storage_id = storage_block.AddInstWithCleanup<SemIR::VarStorage>(
      node_id,
      {.type_id = bool_type_id, .pattern_id = SemIR::AbsoluteInstId::None});
  auto initial_id = AddInst<SemIR::BoolLiteral>(
      context, node_id,
      {.type_id = bool_type_id, .value = SemIR::BoolValue::From(!is_or)});
  auto init_result =
      Initialize(context, node_id,
                 // NOLINTNEXTLINE(performance-move-const-arg)
                 std::move(storage_id), std::move(storage_block), initial_id);
  AddInst<SemIR::Assign>(
      context, node_id,
      {.lhs_id = init_result.storage_id, .rhs_id = init_result.init_id});
  storage_id = init_result.storage_id;

  PackExpansionScope scope = {.kind = PackExpansionScope::Kind::Statement,
                              .start_node_id = node_id};
  context.inst_block_stack().Push();
  scope.body_block_id = context.inst_block_stack().PeekOrAdd();
  scope.cleanup_depth = context.scope_stack().cleanup_scope_depth();
  context.region_stack().PushRegion(scope.body_block_id);

  // Evaluate the operand while `$R` is still `true` for `...and`, or still
  // `false` for `...or`.
  auto result_id = ConvertToValueExpr(context, storage_id);
  auto cond_id = is_or ? AddInst<SemIR::UnaryOperatorNot>(
                             context, node_id,
                             {.type_id = bool_type_id, .operand_id = result_id})
                       : result_id;
  auto operand_block_id =
      AddDominatedBlockAndBranchIf(context, node_id, cond_id);
  auto resume_block_id = AddDominatedBlockAndBranch(context, node_id);
  context.inst_block_stack().Pop();
  context.inst_block_stack().Push(resume_block_id);
  context.inst_block_stack().Push(operand_block_id);
  context.region_stack().AddToRegion(operand_block_id, node_id);
  context.region_stack().AddToRegion(resume_block_id, node_id);
  BeginConditionalExprOperand(context);

  context.pack_expansion_stack().push_back(scope);
  context.node_stack().Push(node_id, storage_id);
  return true;
}

// Finishes `...and` or `...or`: the operand's value is stored in `$R`, the
// element ends in the resumption block, and the expression's value is `$R`
// after the last element.
template <const Parse::NodeKind& StartKind>
static auto HandlePackExpansionReduce(Context& context, Parse::NodeId node_id)
    -> bool {
  auto operand_id = context.node_stack().PopExpr();
  auto storage_id = context.node_stack().Pop<StartKind>();

  operand_id = ConvertToBoolValue(context, node_id, operand_id);
  AddInst<SemIR::Assign>(context, node_id,
                         {.lhs_id = storage_id, .rhs_id = operand_id});

  // The implicit assignment is a full expression in each iteration. Finish
  // the operand's scope on the taken path, before reaching PackExpansionNext.
  // The other path skipped the operand and has no temporaries to destroy.
  AddAndDiscardTemporaryCleanups(context);
  context.scope_stack().Pop();

  auto resume_block_id = context.inst_block_stack().PeekOrAdd(/*depth=*/1);
  AddInst<SemIR::Branch>(context, node_id, {.target_id = resume_block_id});
  context.inst_block_stack().Pop();
  AddInst<SemIR::PackExpansionNext>(context, node_id, {});

  auto scope = context.pack_expansion_stack().pop_back_val();
  CARBON_CHECK(scope.kind == PackExpansionScope::Kind::Statement);
  context.region_stack().PopAndDiscardRegion();
  auto body_block_id = FinishPackExpansionBody(context, node_id, scope,
                                               /*body_is_region=*/true);
  if (!body_block_id) {
    return false;
  }
  if (!body_block_id->has_value()) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  AddPackExpansionStatement(context, node_id, scope, *body_block_id);
  context.node_stack().Push(node_id, ConvertToValueExpr(context, storage_id));
  return true;
}

auto HandleParseNode(Context& context, Parse::PackExpansionAndStartId node_id)
    -> bool {
  return HandlePackExpansionReduceStart(context, node_id, /*is_or=*/false);
}

auto HandleParseNode(Context& context, Parse::PackExpansionOrStartId node_id)
    -> bool {
  return HandlePackExpansionReduceStart(context, node_id, /*is_or=*/true);
}

auto HandleParseNode(Context& context, Parse::PackExpansionAndExprId node_id)
    -> bool {
  return HandlePackExpansionReduce<Parse::NodeKind::PackExpansionAndStart>(
      context, node_id);
}

auto HandleParseNode(Context& context, Parse::PackExpansionOrExprId node_id)
    -> bool {
  return HandlePackExpansionReduce<Parse::NodeKind::PackExpansionOrStart>(
      context, node_id);
}

}  // namespace Carbon::Check
