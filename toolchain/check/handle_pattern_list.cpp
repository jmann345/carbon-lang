// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "common/map.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/class.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/full_pattern_stack.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/struct.h"
#include "toolchain/check/type.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/sem_ir/struct_type_field.h"

namespace Carbon::Check {

// Handle the start of any kind of pattern list.
static auto HandlePatternListStart(Context& context, Parse::NodeId node_id)
    -> bool {
  context.node_stack().Push(node_id);
  context.param_and_arg_refs_stack().Push();
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::ImplicitParamListStartId node_id)
    -> bool {
  context.full_pattern_stack().StartImplicitParamList();
  return HandlePatternListStart(context, node_id);
}

auto HandleParseNode(Context& context, Parse::TuplePatternStartId node_id)
    -> bool {
  // End the pending `ExprRegion`, so that we can start a new one in
  // `HandlePatternListStart`.
  EndEmptyExprRegionForPattern(context);
  return HandlePatternListStart(context, node_id);
}

auto HandleParseNode(Context& context, Parse::StructPatternStartId node_id)
    -> bool {
  EndEmptyExprRegionForPattern(context);
  context.node_stack().Push(node_id);
  context.struct_type_fields_stack().PushArray();
  context.param_and_arg_refs_stack().Push();
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::ExplicitParamListStartId node_id)
    -> bool {
  context.full_pattern_stack().StartExplicitParamList();
  return HandlePatternListStart(context, node_id);
}

// Handle the end of any kind of parameter list (tuple patterns have separate
// logic).
static auto HandleParamListEnd(Context& context, Parse::NodeId node_id,
                               Parse::NodeKind start_kind) -> bool {
  if (context.node_stack().PeekIs(start_kind)) {
    // End the pending region started by a trailing comma, or the opening
    // delimiter of an empty list.
    EndEmptyExprRegionForPattern(context);
  } else {
    // End the pending region for the last pattern in the list.
    EndExprRegionForPattern(context, context.node_stack());
  }
  // Note the Start node remains on the stack, where the param list handler can
  // make use of it.
  auto refs_id = context.param_and_arg_refs_stack().EndAndPop(start_kind);
  context.node_stack().Push(node_id, refs_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::ImplicitParamListId node_id)
    -> bool {
  context.full_pattern_stack().EndImplicitParamList();
  return HandleParamListEnd(context, node_id,
                            Parse::NodeKind::ImplicitParamListStart);
}

auto HandleParseNode(Context& context, Parse::ExplicitParamListId node_id)
    -> bool {
  context.full_pattern_stack().EndExplicitParamList();
  return HandleParamListEnd(context, node_id,
                            Parse::NodeKind::ExplicitParamListStart);
}

auto HandleParseNode(Context& context, Parse::ParenPatternId node_id) -> bool {
  EndExprRegionForPattern(context, context.node_stack());
  auto pattern_id = context.node_stack().PopPattern();
  context.param_and_arg_refs_stack().PopAndDiscard();
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::TuplePatternStart>();
  // Fork (VA-2, D-VA2-9): "if the nearest enclosing delimiters around a `...`
  // are parentheses, they will be interpreted as forming a tuple rather than
  // as grouping" (docs/design/variadics.md, "Pack expansions"), so
  // `(... each x: each T)` is a tuple pattern of one element.
  if (context.insts().Is<SemIR::PackExpansionPattern>(pattern_id)) {
    auto scrutinee_type_id = SemIR::ExtractScrutineeType(
        context.sem_ir(), context.insts().Get(pattern_id).type_id());
    pattern_id = AddInst(
        context,
        SemIR::LocIdAndInst::RuntimeVerified(
            context.sem_ir(), SemIR::LocId(pattern_id),
            SemIR::TuplePattern{
                .type_id = GetPatternType(
                    context,
                    GetTupleType(context, {context.types().GetTypeInstId(
                                              scrutinee_type_id)})),
                .elements_id = context.inst_blocks().Add({pattern_id})}));
  }
  context.node_stack().Push(node_id, pattern_id);
  // Start a new pending `ExprRegion`, to maintain the invariant that one is
  // pending at the end of handling for a pattern.
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::TuplePatternId node_id) -> bool {
  if (context.node_stack().PeekIs(Parse::NodeKind::TuplePatternStart)) {
    // End the pending region started by a trailing comma, or the opening
    // delimiter of an empty list.
    EndEmptyExprRegionForPattern(context);
  } else {
    // End the pending region for the last pattern in the list.
    EndExprRegionForPattern(context, context.node_stack());
  }
  auto refs_id = context.param_and_arg_refs_stack().EndAndPop(
      Parse::NodeKind::TuplePatternStart);
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::TuplePatternStart>();

  if (InNonStaticFieldDecl(context)) {
    CARBON_DIAGNOSTIC(FieldWithTuplePattern, Error,
                      "tuple pattern in field declaration");
    context.emitter().Emit(node_id, FieldWithTuplePattern);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    BeginExprRegionForPattern(context);
    return true;
  }

  const auto& inst_block = context.inst_blocks().Get(refs_id);
  llvm::SmallVector<SemIR::InstId> type_inst_ids;
  type_inst_ids.reserve(inst_block.size());
  for (auto inst : inst_block) {
    auto type_id = ExtractScrutineeType(context.sem_ir(),
                                        context.insts().Get(inst).type_id());
    type_inst_ids.push_back(context.types().GetTypeInstId(type_id));
  }
  auto type_id = GetPatternType(context, GetTupleType(context, type_inst_ids));
  context.node_stack().Push(
      node_id,
      AddInst<SemIR::TuplePattern>(
          context, node_id, {.type_id = type_id, .elements_id = refs_id}));
  // Start a new pending `ExprRegion`, to maintain the invariant that one is
  // pending at the end of handling for a pattern.
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::StructPatternId node_id) -> bool {
  // Fork (W-077, W-372): a trailing `_` field discard, left on the stack by
  // `PatternListUnderscoreField`, licenses unmentioned scrutinee fields
  // (docs/design/pattern_matching.md, "Struct patterns"); it is not an
  // element. The pending region is the empty one the preceding comma (or the
  // start) opened.
  bool has_trailing_discard = false;
  if (context.node_stack().PeekIs(
          Parse::NodeKind::PatternListUnderscoreField)) {
    has_trailing_discard = true;
    context.node_stack()
        .PopAndDiscardSoloNodeId<Parse::NodeKind::PatternListUnderscoreField>();
    EndEmptyExprRegionForPattern(context);
  } else if (context.node_stack().PeekIs(Parse::NodeKind::StructPatternStart)) {
    // End the pending region started by a trailing comma, or the opening
    // delimiter of an empty list.
    EndEmptyExprRegionForPattern(context);
  } else {
    // End the pending region for the last pattern in the list.
    EndExprRegionForPattern(context, context.node_stack());
  }

  if (!context.node_stack().PeekIs(Parse::NodeCategory::MemberName)) {
    // Remove the last parameter from the node stack before collecting names.
    context.param_and_arg_refs_stack().EndNoPop(
        Parse::NodeKind::StructPatternStart);
  }

  auto fields = context.struct_type_fields_stack().PeekArray();

  llvm::SmallVector<Parse::NodeId> field_name_nodes =
      PopStructFieldNameNodes(context, fields.size());

  auto refs_id = context.param_and_arg_refs_stack().EndAndPop(
      Parse::NodeKind::StructPatternStart);

  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::StructPatternStart>();

  if (InNonStaticFieldDecl(context)) {
    CARBON_DIAGNOSTIC(FieldWithStructPattern, Error,
                      "struct pattern in field declaration");
    context.emitter().Emit(node_id, FieldWithStructPattern);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
  } else if (has_trailing_discard && fields.empty()) {
    // Fork (W-077): bare `{_}` is forbidden by the grammar's `_` production,
    // which requires at least one preceding field
    // (docs/design/pattern_matching.md, "Struct patterns").
    CARBON_DIAGNOSTIC(StructPatternDiscardWithoutFields, Error,
                      "`_` in a struct pattern requires at least one named "
                      "field before it");
    context.emitter().Emit(node_id, StructPatternDiscardWithoutFields);
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
  } else if (DiagnoseDuplicateNames(context, field_name_nodes, fields,
                                    StructKind::StructPattern)) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
  } else {
    auto type_id = GetPatternType(
        context,
        GetStructType(context,
                      context.struct_type_fields().AddCanonical(fields)));

    context.node_stack().Push(
        node_id, AddInst<SemIR::StructPattern>(
                     context, node_id,
                     {.type_id = type_id,
                      .elements_id = refs_id,
                      .has_trailing_discard =
                          SemIR::BoolValue::From(has_trailing_discard)}));
  }

  context.struct_type_fields_stack().PopArray();
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context,
                     Parse::StructPatternDesignatedFieldId node_id) -> bool {
  EndExprRegionForPattern(context, context.node_stack());

  auto pattern_id = context.node_stack().PopPattern();
  auto pattern_type_id = context.insts().Get(pattern_id).type_id();
  auto name_id = context.node_stack().Peek<Parse::NodeCategory::MemberName>();

  // NOTE: This check is required for the case when the struct pattern is found
  // in a class field, so the node_stack contains FieldDecls instead of
  // Patterns. See the TODO in the HandleParseNode function for the
  // StructPatternId.
  if (context.sem_ir().types().TryGetAs<SemIR::PatternType>(pattern_type_id)) {
    auto type_id = ExtractScrutineeType(context.sem_ir(), pattern_type_id);

    auto type_inst = context.types().GetTypeInstId(type_id);

    context.struct_type_fields_stack().AppendToTop(
        {.name_id = name_id, .type_inst_id = type_inst});

    context.node_stack().Push(node_id, pattern_id);
  } else {
    context.struct_type_fields_stack().AppendToTop(
        {.name_id = name_id, .type_inst_id = SemIR::ErrorInst::TypeInstId});
    context.node_stack().Push(node_id, pattern_id);
  }

  // Start a new pending `ExprRegion`, to maintain the invariant that one is
  // pending at the end of handling for a pattern.
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context,
                     Parse::PatternListUnderscoreFieldId node_id) -> bool {
  // Fork (W-077, W-372): in the refutable contexts (a `match` arm's pattern,
  // a pattern condition, `let`-`else`: `FullPatternStack::Kind::MatchCaseArm`)
  // the `_` field discard is not an element. It is left on the node stack for
  // the enclosing struct pattern's end handler, which records it on the
  // `StructPattern` (`has_trailing_discard`) for the match pre-work that walks
  // the scrutinee's own type; the element region the preceding comma (or the
  // start) opened stays pending and empty. Every other lane (`let`, `var`,
  // parameters, class-scope `let`) is upstream's conversion-first lane, which
  // converts the initializer to the pattern's own struct type and would read
  // no discard, so it keeps upstream's TODO (W-079; UA-3 review fold A-M2).
  if (!context.full_pattern_stack().CurrentKindIs(
          FullPatternStack::Kind::MatchCaseArm)) {
    return context.TODO(node_id, "Struct pattern underscore field");
  }
  context.node_stack().Push(node_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::PatternListCommaId /*node_id*/)
    -> bool {
  // Fork (W-372): a trailing comma after a struct pattern's `_` field
  // (upstream 5ae3dcaa9) moves no element; the discard stays on the stack.
  if (context.node_stack().PeekIs(
          Parse::NodeKind::PatternListUnderscoreField)) {
    return true;
  }
  EndExprRegionForPattern(context, context.node_stack());
  context.param_and_arg_refs_stack().ApplyComma();
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::DefaultValueUnspecifiedId node_id)
    -> bool {
  return context.TODO(node_id, "unspecified default values");
}

auto HandleParseNode(Context& context,
                     Parse::DefaultValueExprStartId /*node_id*/) -> bool {
  // We want to check the default value expression as a normal expression,
  // and not convert it into a pattern.
  EndEmptyExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::DefaultValuePatternId node_id)
    -> bool {
  auto [expr_node_id, expr_inst_id] = context.node_stack().PopExprWithNodeId();

  // Ensure we are in an explicit parameter list, otherwise issue a diagnostic.
  auto full_pattern_kind = context.full_pattern_stack().CurrentKind();
  if (full_pattern_kind != FullPatternStack::Kind::ExplicitParamList) {
    CARBON_DIAGNOSTIC(PatternDefaultValueNotInParameterList, Error,
                      "default values are only supported in parameter lists");
    context.emitter().Emit(LocIdForDiagnostics(expr_node_id),
                           PatternDefaultValueNotInParameterList);
    expr_inst_id = SemIR::ErrorInst::InstId;
  }

  if (!context.constant_values().Get(expr_inst_id).is_constant()) {
    CARBON_DIAGNOSTIC(PatternDefaultValueNotConstant, Error,
                      "default value is not a constant");
    context.emitter().Emit(
        LocIdForDiagnostics(context.insts().GetCanonicalLocId(expr_inst_id)),
        PatternDefaultValueNotConstant);
    expr_inst_id = SemIR::ErrorInst::InstId;
  }

  // Next on the node stack should be the pattern for which this default was
  // specified. We pop that so we can issue the DefaultValuePattern in its
  // place.
  auto pattern_inst_id = context.node_stack().PopPattern();

  // Fork (VA-1, D-VA-5): the variadics design does not say how default values
  // beside a pack bind, or what a default for a pack would be. A default
  // before the pack is diagnosed by the pack expansion pattern.
  auto is_pack_expansion = [&](SemIR::InstId inst_id) {
    return context.insts().Is<SemIR::PackExpansionPattern>(inst_id);
  };
  if (is_pack_expansion(pattern_inst_id) ||
      llvm::any_of(
          context.param_and_arg_refs_stack().PeekCurrentBlockContents(),
          is_pack_expansion)) {
    return context.TODO(node_id,
                        "default value in a parameter list with a pack "
                        "expansion pattern");
  }
  auto pattern_type_id = context.insts().Get(pattern_inst_id).type_id();
  auto scrutinee_type_id =
      SemIR::ExtractScrutineeType(context.sem_ir(), pattern_type_id);
  auto converted_inst_id = ConvertToValueOfType(
      context, SemIR::LocId(expr_inst_id), expr_inst_id, scrutinee_type_id);

  // The default value pattern should have the same type as the subpattern.
  auto default_value_inst_id =
      AddInst<SemIR::DefaultValuePattern>(context, node_id,
                                          {.type_id = pattern_type_id,
                                           .subpattern_id = pattern_inst_id,
                                           .value_id = converted_inst_id});
  context.node_stack().Push(node_id, default_value_inst_id);

  // We turned off expr region for pattern checking while parsing the default
  // value expression, so turn it back on again for further pattern checking.
  BeginExprRegionForPattern(context);
  return true;
}

}  // namespace Carbon::Check
