// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/context.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_component.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pointer_dereference.h"
#include "toolchain/check/return.h"
#include "toolchain/check/type.h"
#include "toolchain/lex/token_kind.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto HandleParseNode(Context& context, Parse::MemberAccessExprId node_id)
    -> bool {
  auto node_kind = context.node_stack().PeekNodeKind();

  if (node_kind == Parse::NodeKind::ParenExpr) {
    auto member_expr_id = context.node_stack().PopExpr();
    auto base_id = context.node_stack().PopExpr();
    auto member_id =
        PerformCompoundMemberAccess(context, node_id, base_id, member_expr_id);
    context.node_stack().Push(node_id, member_id);
  } else if (node_kind == Parse::NodeKind::IntLiteral) {
    auto index_inst_id = context.node_stack().PopExpr();
    auto tuple_inst_id = context.node_stack().PopExpr();

    auto tuple_value_inst_id =
        PerformTupleAccess(context, node_id, tuple_inst_id, index_inst_id);

    context.node_stack().Push(node_id, tuple_value_inst_id);
  } else {
    SemIR::NameId name_id = context.node_stack().PopName();
    auto base_id = context.node_stack().PopExpr();
    auto member_id = PerformMemberAccess(context, node_id, base_id, name_id);
    context.node_stack().Push(node_id, member_id);
  }
  return true;
}

auto HandleParseNode(Context& context, Parse::PointerMemberAccessExprId node_id)
    -> bool {
  auto node_kind = context.node_stack().PeekNodeKind();

  if (node_kind == Parse::NodeKind::ParenExpr) {
    auto member_expr_id = context.node_stack().PopExpr();
    auto base_id = context.node_stack().PopExpr();
    auto deref_base_id = PerformPointerDereference(
        context, node_id, base_id, PointerDereferenceKind::Arrow);
    auto member_id = PerformCompoundMemberAccess(context, node_id,
                                                 deref_base_id, member_expr_id);
    context.node_stack().Push(node_id, member_id);
  } else if (node_kind == Parse::NodeKind::IntLiteral) {
    auto index_inst_id = context.node_stack().PopExpr();
    auto tuple_pointer_inst_id = context.node_stack().PopExpr();
    auto tuple_inst_id = PerformPointerDereference(
        context, node_id, tuple_pointer_inst_id, PointerDereferenceKind::Arrow);
    auto tuple_value_inst_id =
        PerformTupleAccess(context, node_id, tuple_inst_id, index_inst_id);

    context.node_stack().Push(node_id, tuple_value_inst_id);
  } else {
    SemIR::NameId name_id = context.node_stack().PopName();
    auto base_id = context.node_stack().PopExpr();
    auto deref_base_id = PerformPointerDereference(
        context, node_id, base_id, PointerDereferenceKind::Arrow);
    auto member_id =
        PerformMemberAccess(context, node_id, deref_base_id, name_id);
    context.node_stack().Push(node_id, member_id);
  }

  return true;
}

// Returns the `NameId` for an identifier node.
static auto GetIdentifierAsNameId(
    Context& context,
    Parse::NodeIdOneOf<Parse::IdentifierNameNotBeforeSignatureId,
                       Parse::IdentifierNameMaybeBeforeSignatureId,
                       Parse::IdentifierNameExprId>
        node_id) -> SemIR::NameId {
  CARBON_CHECK(!context.parse_tree().node_has_error(node_id),
               "TODO: Support checking error parse nodes");
  auto token = context.parse_tree().node_token(node_id);
  return SemIR::NameId::ForIdentifier(context.tokens().GetIdentifier(token));
}

// Handle a name that is used as an expression by performing unqualified name
// lookup.
static auto HandleNameAsExpr(Context& context, Parse::NodeId node_id,
                             SemIR::NameId name_id) -> SemIR::InstId {
  auto result = LookupUnqualifiedName(context, node_id, name_id);
  // The design gives a pack's name without `each` no
  // meaning yet, and leaves it open for operations on the whole sequence
  // (proposals/p002240-variadics.md, "Omit each-names").
  if (context.pack_binding_arities().Contains(
          result.scope_result.target_inst_id())) {
    context.TODO(node_id, "use of a pack's name without `each`");
    return SemIR::ErrorInst::InstId;
  }
  if (!TryGetLookupResultInCurrentScope(context, node_id, name_id, result)) {
    return SemIR::ErrorInst::InstId;
  }
  return BuildNameRef(context, node_id, name_id,
                      result.scope_result.target_inst_id(), result.specific_id);
}

auto HandleParseNode(Context& context,
                     Parse::IdentifierNameNotBeforeSignatureId node_id)
    -> bool {
  // The parent is responsible for binding the name.
  context.node_stack().Push(node_id, GetIdentifierAsNameId(context, node_id));
  return true;
}

auto HandleParseNode(Context& context,
                     Parse::IdentifierNameMaybeBeforeSignatureId node_id)
    -> bool {
  // Push a pattern block stack entry to handle the parameter pattern.
  context.pattern_block_stack().Push();
  context.full_pattern_stack().PushParameterizedDecl();
  // The parent is responsible for binding the name.
  context.node_stack().Push(node_id, GetIdentifierAsNameId(context, node_id));
  return true;
}

auto HandleParseNode(Context& context, Parse::IdentifierNameExprId node_id)
    -> bool {
  auto name_id = GetIdentifierAsNameId(context, node_id);
  context.node_stack().Push(node_id,
                            HandleNameAsExpr(context, node_id, name_id));
  return true;
}

auto HandleParseNode(Context& context, Parse::BaseNameId node_id) -> bool {
  context.node_stack().Push(node_id, SemIR::NameId::Base);
  return true;
}

auto HandleParseNode(Context& context, Parse::SelfTypeNameId node_id) -> bool {
  context.node_stack().Push(node_id, SemIR::NameId::SelfType);
  return true;
}

auto HandleParseNode(Context& context, Parse::SelfTypeNameExprId node_id)
    -> bool {
  context.node_stack().Push(
      node_id, HandleNameAsExpr(context, node_id, SemIR::NameId::SelfType));
  return true;
}

auto HandleParseNode(Context& context, Parse::SelfValueNameId node_id) -> bool {
  context.node_stack().Push(node_id, SemIR::NameId::SelfValue);
  return true;
}

auto HandleParseNode(Context& context, Parse::SelfValueNameExprId node_id)
    -> bool {
  context.node_stack().Push(
      node_id, HandleNameAsExpr(context, node_id, SemIR::NameId::SelfValue));
  return true;
}

// Common logic for name qualifiers.
static auto ApplyNameQualifier(Context& context) -> bool {
  context.decl_name_stack().ApplyNameQualifier(PopNameComponent(context));
  return true;
}

auto HandleParseNode(Context& context,
                     Parse::IdentifierNameQualifierWithParamsId /*node_id*/)
    -> bool {
  return ApplyNameQualifier(context);
}

auto HandleParseNode(Context& context,
                     Parse::IdentifierNameQualifierWithoutParamsId /*node_id*/)
    -> bool {
  return ApplyNameQualifier(context);
}

// Returns the declared return type of the enclosing function if the designator
// being checked starts the expression of a `return` statement, as in
// `return .Failure(e);`, and `None` otherwise: "interpreted as if the
// function's return type appeared immediately prior to the `.` character"
// (proposals/p000157-design-direction-for-sum-types.md). A deduced return type
// is not known yet. The designator is checked right after the `return` when it
// is the first operand of the returned expression, which includes
// `return (.Dot);` and `return -.X;`: like `return T.Dot`, these read the
// member of the return type `T`.
static auto GetDesignatorReturnType(Context& context) -> SemIR::TypeId {
  if (context.node_stack().PeekNodeKind() !=
          Parse::NodeKind::ReturnStatementStart ||
      !context.scope_stack().IsInFunctionScope()) {
    return SemIR::TypeId::None;
  }
  const auto& function = GetCurrentFunctionForReturn(context);
  if (!function.return_type_inst_id.has_value() ||
      function.deduced_return_kind !=
          SemIR::Function::DeducedReturnKind::None) {
    return SemIR::TypeId::None;
  }
  return context.types().GetTypeIdForTypeInstId(function.return_type_inst_id);
}

auto HandleParseNode(Context& context, Parse::DesignatorExprId node_id)
    -> bool {
  SemIR::NameId name_id = context.node_stack().PopName();

  if (name_id == SemIR::NameId::SelfType) {
    // Look up `.Self`.
    SemIR::InstId period_self_id =
        HandleNameAsExpr(context, node_id, SemIR::NameId::PeriodSelf);
    context.node_stack().Push(node_id, period_self_id);
  } else if (auto return_type_id = GetDesignatorReturnType(context);
             return_type_id.has_value()) {
    // `return .Member...;` names a member of the declared return type, which
    // is the type known from context (proposals/p000157, and
    // docs/design/error_handling.md, "Constructing results").
    auto member_id = PerformMemberAccess(
        context, node_id, context.types().GetTypeInstId(return_type_id),
        name_id);
    context.node_stack().Push(node_id, member_id);
  } else {
    // Otherwise this is `.Member`, so look up `.Self` and then `Member` in
    // `.Self`.
    SemIR::InstId period_self_id = SemIR::InstId::None;
    {
      // TODO: Pass a diagnoser to `HandleNameAsExpr`, so that this can emit
      // "name `.Self` implicitly referenced by designated expression, but not
      // found" in place of labeling the "name `.Self` not found" diagnostic.
      Diagnostics::ContextScope diagnostic_context(
          &context.emitter(), [&](auto& builder) {
            CARBON_DIAGNOSTIC_LABEL(
                NoPeriodSelfForDesignator,
                "designator may only be used when `.Self` is in scope");
            builder.Attach(SemIR::LocId::None, NoPeriodSelfForDesignator);
          });
      period_self_id =
          HandleNameAsExpr(context, node_id, SemIR::NameId::PeriodSelf);
    }
    auto member_id =
        PerformMemberAccess(context, node_id, period_self_id, name_id);
    context.node_stack().Push(node_id, member_id);
  }
  return true;
}

auto HandleParseNode(Context& context, Parse::RewriteDesignatorExprId node_id)
    -> bool {
  SemIR::NameId name_id = context.node_stack().PopName();

  // Look up `.Self` and then `Member` in `.Self`.
  SemIR::InstId period_self_id =
      HandleNameAsExpr(context, node_id, SemIR::NameId::PeriodSelf);
  auto member_id =
      BuildRewriteTarget(context, node_id, period_self_id, name_id);

  auto const_id = context.constant_values().Get(member_id);
  if (const_id != SemIR::ErrorInst::ConstantId &&
      !context.constant_values().InstIs<SemIR::RewriteTarget>(const_id)) {
    CARBON_DIAGNOSTIC(RewriteNotDesignator, Error,
                      "rewrite target is not a member access designator for an "
                      "associated constant");
    context.emitter().Emit(node_id, RewriteNotDesignator);
    member_id = SemIR::ErrorInst::InstId;
  }

  context.node_stack().Push(node_id, member_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::PackageExprId node_id) -> bool {
  AddInstAndPush<SemIR::NameRef>(
      context, node_id,
      {.type_id = GetSingletonType(context, SemIR::NamespaceType::TypeInstId),
       .name_id = SemIR::NameId::PackageKeyword,
       .value_id = SemIR::Namespace::PackageInstId});
  return true;
}

auto HandleParseNode(Context& context, Parse::CoreNameExprId node_id) -> bool {
  // TODO: Unqualified lookup will never find anything; perform lookup directly
  // into file scope.
  context.node_stack().Push(
      node_id, HandleNameAsExpr(context, node_id, SemIR::NameId::Core));
  return true;
}

auto HandleParseNode(Context& context, Parse::CppNameExprId node_id) -> bool {
  // TODO: Unqualified lookup will never find anything; perform lookup directly
  // into file scope.
  context.node_stack().Push(
      node_id, HandleNameAsExpr(context, node_id, SemIR::NameId::Cpp));
  return true;
}

}  // namespace Carbon::Check
