// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <optional>

#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/call.h"
#include "toolchain/check/class.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/decl_introducer_state.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/keyword_modifier_set.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/modifiers.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/refutable_binding.h"
#include "toolchain/check/type.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/lex/token_kind.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/parse/node_kind.h"
#include "toolchain/parse/typed_nodes.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/name_scope.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/type.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Handles the end of the declaration region of an associated constant. This is
// called at the `=` or the `;` of the declaration, whichever comes first.
static auto EndAssociatedConstantDeclRegion(Context& context,
                                            SemIR::InterfaceId interface_id)
    -> void {
  // Peek the pattern. For a valid associated constant, the corresponding
  // instruction will be an `AssociatedConstantDecl` instruction.
  auto decl_id = context.node_stack().PeekPattern();
  auto assoc_const_decl =
      context.insts().GetAs<SemIR::AssociatedConstantDecl>(decl_id);
  auto& assoc_const =
      context.associated_constants().Get(assoc_const_decl.assoc_const_id);

  // Build a corresponding associated entity and add it into scope.
  //
  // TODO: The instruction is added to the associated constant's decl block.
  // It probably should be in the interface-with-self body instead.
  auto assoc_id = BuildAssociatedEntity(context, interface_id, decl_id);
  auto name_context = context.decl_name_stack().MakeUnqualifiedName(
      context.node_stack().PeekNodeId(), assoc_const.name_id);
  auto access_kind = context.decl_introducer_state_stack()
                         .innermost()
                         .modifier_set.GetAccessKind();
  context.decl_name_stack().AddNameOrDiagnose(name_context, assoc_id,
                                              access_kind);
}

template <Lex::TokenKind::RawEnumType Kind>
static auto HandleIntroducer(Context& context, Parse::NodeId node_id) -> bool {
  // Field and associated-constant requirements in a `template constraint` are
  // deferred. A plain constraint's members are not supported yet and are left
  // as they are.
  if (auto constraint_decl =
          context.scope_stack()
              .TryGetCurrentScopeAs<SemIR::NamedConstraintWithSelfDecl>();
      constraint_decl && context.named_constraints()
                             .Get(constraint_decl->named_constraint_id)
                             .is_template) {
    context.TODO(node_id, Kind == Lex::TokenKind::Var
                              ? "field requirement in `template constraint`"
                              : "associated constant requirement in `template "
                                "constraint`");
  }
  context.decl_introducer_state_stack().Push<Kind>();
  // Push a bracketing node and pattern block to establish the pattern context.
  context.node_stack().Push(node_id);
  context.pattern_block_stack().Push();
  if (context.scope_stack().TryGetCurrentScopeAs<SemIR::ClassDecl>()) {
    if constexpr (Kind == Lex::TokenKind::Var) {
      context.full_pattern_stack().PushClassScopeVarDecl();
    } else {
      static_assert(Kind == Lex::TokenKind::Let);
      context.full_pattern_stack().PushClassScopeLetDecl();
    }
  } else {
    context.full_pattern_stack().PushNameBindingDecl();
  }
  BeginExprRegionForPattern(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::LetIntroducerId node_id) -> bool {
  return HandleIntroducer<Lex::TokenKind::Let>(context, node_id);
}

auto HandleParseNode(Context& context,
                     Parse::AssociatedConstantIntroducerId node_id) -> bool {
  // Collect the declarations nested in the associated constant in a decl
  // block. This is popped by FinishAssociatedConstantDecl.
  context.inst_block_stack().Push();
  return HandleIntroducer<Lex::TokenKind::Let>(context, node_id);
}

auto HandleParseNode(Context& context, Parse::VariableIntroducerId node_id)
    -> bool {
  return HandleIntroducer<Lex::TokenKind::Var>(context, node_id);
}

// `let P = e else { ... }` / `var P = e else { ... }`: a refutable pattern
// binding whose else block must not complete normally, with the bindings
// landing in the ENCLOSING scope. Checked on the `match` case-arm machinery
// (refutable_binding.h): the pattern is checked first, with an unknown
// scrutinee type; the initializer follows; `LetElse` tests and branches; the
// else block is checked; and `LetElseDecl` binds on the success path.
auto HandleParseNode(Context& context, Parse::LetElseIntroducerId node_id)
    -> bool {
  // The else block must `return`, `break` or `continue`, none of which exists
  // outside a function body; the parser cannot tell statement `let` from
  // file or class scope `let`, so the form is gated here. Returning false
  // aborts checking the file.
  if (!context.scope_stack().IsInFunctionScope()) {
    CARBON_DIAGNOSTIC(LetElseOutsideFunction, Error,
                      "`let`-`else` declaration can only be used inside a "
                      "function body");
    context.emitter().Emit(node_id, LetElseOutsideFunction);
    return false;
  }
  // No scope is pushed: the bindings belong to the enclosing scope, the
  // `let` discipline. `BeginRefutableBinding` pushes the `Let` introducer
  // state for both spellings (the `var` spelling's pattern is a
  // `VariablePattern`, which is what makes it `var`).
  BeginRefutableBinding(context, node_id);
  context.node_stack().Push(node_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::VariablePatternId node_id)
    -> bool {
  EndExprRegionForPattern(context, context.node_stack());
  auto subpattern_id = context.node_stack().PopPattern();
  auto type_id = context.insts().Get(subpattern_id).type_id();

  if (subpattern_id == SemIR::ErrorInst::InstId) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    BeginExprRegionForPattern(context);
    return true;
  }

  bool returned =
      context.decl_introducer_state_stack().innermost().modifier_set.HasAnyOf(
          KeywordModifierSet::Returned);
  if (returned &&
      llvm::is_contained(context.full_pattern_stack().PeekAutoBindings(),
                         subpattern_id)) {
    // The storage of a `returned var` depends on its type, which `auto` leaves
    // unknown until the initializer is checked.
    return context.TODO(node_id, "`returned var` with type `auto`");
  }

  auto add_local_var = [&]() -> SemIR::InstId {
    auto pattern_id = AddInst<SemIR::VarPattern>(
        context, node_id, {.type_id = type_id, .subpattern_id = subpattern_id});
    auto storage_id = GetOrAddVarStorage(context, pattern_id, returned);
    context.full_pattern_stack().AddLocalVarPattern(
        {.pattern_id = pattern_id, .storage_id = storage_id});
    return pattern_id;
  };

  auto pattern_id = SemIR::InstId::None;
  // In a parameter list, a `var` pattern is always a single `Call` parameter,
  // even if it contains multiple binding patterns.
  switch (context.full_pattern_stack().CurrentKind()) {
    case FullPatternStack::Kind::ExplicitParamList:
    case FullPatternStack::Kind::ImplicitParamList:
      pattern_id = AddInst<SemIR::VarParamPattern>(
          context, node_id,
          {.type_id = type_id, .subpattern_id = subpattern_id});
      break;
    case FullPatternStack::Kind::ClassScopeLetDecl:
    case FullPatternStack::Kind::NameBindingDecl:
      pattern_id = add_local_var();
      break;
    case FullPatternStack::Kind::ClassScopeVarDecl:
      if (InStaticClassScopeVar(context)) {
        // Handle static class fields the same as NameBindingDecls.
        pattern_id = add_local_var();
      } else {
        // For non-static class fields, a `FieldDecl` was created in
        // `AddBindingPattern`. Use that as the `pattern_id` so that
        // it's available when handling initializers.
        pattern_id = context.field_decls_stack().PeekArray().back();
      }
      break;
    case FullPatternStack::Kind::MatchCaseArm:
      // A `var` pattern in a `match` `case` arm gets no storage here: the
      // arm's full-pattern frame is popped before the bind pass runs and
      // match arms have no pattern initializer, so the frame-indexed
      // storage lookup `add_local_var()` feeds is unusable — the bind pass
      // emits `VarStorage` on demand instead, in the arm's body block, so
      // each arm gets its own object (docs/design/pattern_matching.md, "Pattern
      // match control flow"). The binding-free spelling, such as `case var 5`,
      // stays behind its own gate: there is nothing to bind, so the on-demand
      // storage design has no lane for it.
      if (!MatchCasePatternHasBindings(context, subpattern_id)) {
        return context.TODO(
            context.match_case_stack().back().introducer_node_id,
            "binding-free `var` in match `case` pattern");
      }
      pattern_id = AddInst<SemIR::VarPattern>(
          context, node_id,
          {.type_id = type_id, .subpattern_id = subpattern_id});
      break;
    case FullPatternStack::Kind::NotInEitherParamList:
      CARBON_FATAL("Unreachable");
  }

  context.node_stack().Push(node_id, pattern_id);
  BeginExprRegionForPattern(context);
  return true;
}

// Handle the end of the full-pattern of a let/var declaration (before the
// start of the initializer, if any).
static auto EndFullPattern(Context& context) -> void {
  EndExprRegionForPattern(context, context.node_stack());
  if (context.name_scopes().InstIs<SemIR::InterfaceWithSelfDecl>(
          context.scope_stack().PeekNameScopeId())) {
    // Don't emit NameBindingDecl for an associated constant, because it will
    // always be empty.
    context.pattern_block_stack().PopAndDiscard();
    return;
  }

  // For non-static class fields, a `FieldDecl` has been created; skip
  // creating a name binding and var storage.
  if (InNonStaticFieldDecl(context)) {
    return;
  }
}

static auto StartPatternInitializer(Context& context) -> bool {
  if (UseGlobalInit(context)) {
    context.global_init().Resume();
  }
  context.full_pattern_stack().StartPatternInitializer();
  return true;
}

static auto EndPatternInitializer(Context& context) -> void {
  if (UseGlobalInit(context)) {
    context.global_init().Suspend();
  }
  context.full_pattern_stack().EndPatternInitializer();
}

static auto HandleInitializer(Context& context, Parse::NodeId node_id) -> bool {
  if (context.full_pattern_stack().CurrentKind() ==
      FullPatternStack::Kind::MatchCaseArm) {
    // The `=` of a `let`-`else` declaration: the pattern root stays on the
    // node stack beneath this solo node, and the initializer checks with the
    // bindings tombstoned.
    EndRefutableBindingPattern(context);
    context.node_stack().Push(node_id);
    return true;
  }
  EndFullPattern(context);
  context.node_stack().Push(node_id);
  StartPatternInitializer(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::LetInitializerId node_id)
    -> bool {
  return HandleInitializer(context, node_id);
}

auto HandleParseNode(Context& context,
                     Parse::AssociatedConstantInitializerId node_id) -> bool {
  EndFullPattern(context);
  auto interface_decl =
      context.scope_stack().GetCurrentScopeAs<SemIR::InterfaceWithSelfDecl>();
  EndAssociatedConstantDeclRegion(context, interface_decl.interface_id);
  context.node_stack().Push(node_id);
  StartPatternInitializer(context);
  return true;
}

auto HandleParseNode(Context& context, Parse::VariableInitializerId node_id)
    -> bool {
  return HandleInitializer(context, node_id);
}

// Make a default initialization expression for a `var` declaration.
static auto MakeDefaultInit(Context& context, SemIR::LocId loc_id,
                            SemIR::InstId pattern_id) -> SemIR::InstId {
  loc_id = context.insts().GetLocIdForDesugaring(loc_id);

  // Extract the matched type from the pattern.
  //
  // TODO: Diagnose if the pattern doesn't have a type, for example `var 123;`
  // or `var a: auto;`.
  auto pattern_type_id = context.insts().Get(pattern_id).type_id();
  auto type_inst_id = context.types().GetTypeInstId(
      SemIR::ExtractExpectedScrutineeType(context.sem_ir(), pattern_type_id));
  if (type_inst_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }

  // Form `Type as Core.DefaultOrUnformed`.
  auto interface_id =
      LookupNameInCore(context, loc_id, CoreIdentifier::DefaultOrUnformed);
  auto interface_type = ExprAsType(context, loc_id, interface_id);
  auto facet_id = ConvertToValueOfType(context, loc_id, type_inst_id,
                                       interface_type.type_id);

  // Form a call to `facet.Op()`.
  auto op_name_id = context.core_identifiers().AddNameId(CoreIdentifier::Op);
  auto op_id = PerformMemberAccess(context, loc_id, facet_id, op_name_id);
  return PerformCall(context, loc_id, op_id, {});
}

namespace {
// State from HandleDecl, returned for type-specific handling.
struct DeclInfo {
  // The optional initializer.
  SemIR::InstId init_id = SemIR::InstId::None;
  // The pattern. For an associated constant, this is the associated constant
  // declaration.
  SemIR::InstId pattern_id = SemIR::InstId::None;
  DeclIntroducerState introducer = DeclIntroducerState();
};
}  // namespace

// Handles common logic for `let` and `var` declarations.
// TODO: There's still a lot of divergence here, including logic in
// handle_binding_pattern. These should really be better unified.
template <const Lex::TokenKind& IntroducerTokenKind,
          const Parse::NodeKind& IntroducerNodeKind,
          const Parse::NodeKind& InitializerNodeKind>
static auto HandleDecl(Context& context, Parse::NodeId node_id) -> DeclInfo {
  DeclInfo decl_info = DeclInfo();
  bool in_non_static_field_decl = InNonStaticFieldDecl(context);

  // Handle the optional initializer.
  if (context.node_stack().PeekNextIs(InitializerNodeKind)) {
    decl_info.init_id = context.node_stack().PopExpr();
    context.node_stack().PopAndDiscardSoloNodeId<InitializerNodeKind>();
    EndPatternInitializer(context);
  } else {
    EndFullPattern(context);

    // For an associated constant declaration, handle the completed declaration
    // now. We will have done this at the `=` if there was an initializer.
    if constexpr (IntroducerNodeKind ==
                  Parse::NodeKind::AssociatedConstantIntroducer) {
      auto interface_decl =
          context.scope_stack()
              .GetCurrentScopeAs<SemIR::InterfaceWithSelfDecl>();
      EndAssociatedConstantDeclRegion(context, interface_decl.interface_id);
    }

    // A non-class variable declaration without an explicit initializer
    // is initialized by calling `(T as Core.DefaultOrUnformed).Op()`.
    if (!in_non_static_field_decl) {
      if constexpr (IntroducerNodeKind == Parse::NodeKind::VariableIntroducer) {
        if (!context.full_pattern_stack().PeekAutoBindings().empty()) {
          // There is no initializer whose type `auto` could take.
          CARBON_DIAGNOSTIC(AutoBindingWithoutInitializer, Error,
                            "`var` declaration with type `auto` must have an "
                            "initializer");
          context.emitter().Emit(LocIdForDiagnostics::TokenOnly(node_id),
                                 AutoBindingWithoutInitializer);
          StartPatternInitializer(context);
          decl_info.init_id = SemIR::ErrorInst::InstId;
          EndPatternInitializer(context);
        } else {
          StartPatternInitializer(context);
          decl_info.init_id = MakeDefaultInit(
              context, node_id, context.node_stack().PeekPattern());
          EndPatternInitializer(context);
        }
      }
    }
  }

  decl_info.pattern_id = context.node_stack().PopPattern();

  context.node_stack().PopAndDiscardSoloNodeId<IntroducerNodeKind>();

  // Process declaration modifiers.
  // TODO: For a qualified `let` or `var` declaration, this should use the
  // target scope of the name introduced in the declaration. See #2590.
  auto parent_scope_inst =
      context.name_scopes()
          .GetInstIfValid(context.scope_stack().PeekNameScopeId())
          .second;
  decl_info.introducer = context.decl_introducer_state_stack().innermost();
  CheckAccessModifiersOnDecl(context, decl_info.introducer, parent_scope_inst);

  return decl_info;
}

// Diagnoses a `let` declaration (or `let`-`else` declaration) without an
// initializer, at the declaration's token.
static auto DiagnoseExpectedInitializerAfterLet(Context& context,
                                                Parse::NodeId node_id) -> void {
  CARBON_DIAGNOSTIC(ExpectedInitializerAfterLet, Error,
                    "expected `=`; `let` declaration must have an initializer");
  context.emitter().Emit(LocIdForDiagnostics::TokenOnly(node_id),
                         ExpectedInitializerAfterLet);
}

auto HandleParseNode(Context& context, Parse::LetDeclId node_id) -> bool {
  auto decl_info =
      HandleDecl<Lex::TokenKind::Let, Parse::NodeKind::LetIntroducer,
                 Parse::NodeKind::LetInitializer>(context, node_id);

  LimitModifiersOnDecl(
      context, decl_info.introducer,
      KeywordModifierSet::Access | KeywordModifierSet::Interface);

  // Diagnose interface modifiers given that we're not building an associated
  // constant. We use this rather than `LimitModifiersOnDecl` to get a more
  // specific error.
  RequireDefaultFinalOnlyInInterfaces(context, decl_info.introducer,
                                      SemIR::NameScopeId::None,
                                      /*is_definition=*/false);

  if (decl_info.init_id.has_value()) {
    if (!ResolveAutoBindings(context, node_id, decl_info.pattern_id,
                             decl_info.init_id)) {
      return false;
    }
    LocalPatternMatch(context, node_id, decl_info.pattern_id,
                      decl_info.init_id);
  } else {
    DiagnoseExpectedInitializerAfterLet(context, node_id);
    if (!ResolveAutoBindings(context, node_id, decl_info.pattern_id,
                             SemIR::InstId::None)) {
      return false;
    }
    if (context.insts().Is<SemIR::SymbolicBindingPattern>(
            decl_info.pattern_id)) {
      // Finish the placeholder so a later use sees an error.
      LocalPatternMatch(context, node_id, decl_info.pattern_id,
                        SemIR::ErrorInst::InstId);
    }
  }

  auto pattern_block_id = context.pattern_block_stack().Pop();
  if (!InNonStaticFieldDecl(context)) {
    AddInst<SemIR::NameBindingDecl>(context, node_id,
                                    {.pattern_block_id = pattern_block_id});

    // Objects created in a name binding declaration live until the end of the
    // scope.
    context.scope_stack().DeferCleanups();
  }

  context.full_pattern_stack().PopFullPattern();

  // Keep the introducer on the stack until we've finished processing the
  // declaration so we can detect when we're processing an initializer for a
  // global let or var.
  context.decl_introducer_state_stack().Pop<Lex::TokenKind::Let>();
  return true;
}

auto HandleParseNode(Context& context, Parse::AssociatedConstantDeclId node_id)
    -> bool {
  auto decl_info = HandleDecl<Lex::TokenKind::Let,
                              Parse::NodeKind::AssociatedConstantIntroducer,
                              Parse::NodeKind::AssociatedConstantInitializer>(
      context, node_id);
  context.full_pattern_stack().PopFullPattern();
  context.decl_introducer_state_stack().Pop<Lex::TokenKind::Let>();

  LimitModifiersOnDecl(
      context, decl_info.introducer,
      KeywordModifierSet::Access | KeywordModifierSet::Interface);

  auto interface_scope =
      context.scope_stack().GetCurrentScopeAs<SemIR::InterfaceWithSelfDecl>();
  // The `AssociatedConstantDecl` instruction and the corresponding
  // `AssociatedConstant` entity are built as part of handling the binding
  // pattern, but we still need to attach the default value, if any is
  // specified.
  if (decl_info.pattern_id == SemIR::ErrorInst::InstId) {
    const auto& interface =
        context.interfaces().Get(interface_scope.interface_id);
    context.name_scopes().Get(interface.scope_with_self_id).set_has_error();
    context.inst_block_stack().Pop();
    return true;
  }
  auto decl = context.insts().GetAs<SemIR::AssociatedConstantDecl>(
      decl_info.pattern_id);

  bool is_default =
      decl_info.introducer.modifier_set.HasAnyOf(KeywordModifierSet::Default);
  if (decl_info.introducer.modifier_set.HasAnyOf(KeywordModifierSet::Final)) {
    context.TODO(decl_info.introducer.modifier_node_id(ModifierOrder::Decl),
                 "interface modifier");
  }

  // A `default let` gives the value that an impl uses when it gives none
  // (docs/design/generics/details.md, "Interface defaults").
  if (decl_info.init_id.has_value()) {
    auto default_value_id =
        ConvertToValueOfType(context, node_id, decl_info.init_id, decl.type_id);
    // TODO: Diagnose an initializer without `default`, which gives impls no
    // value.
    if (is_default) {
      if (!context.constant_values().Get(default_value_id).is_constant()) {
        CARBON_DIAGNOSTIC(AssociatedConstantDefaultNotConstant, Error,
                          "default value of an associated constant is not "
                          "constant");
        context.emitter().Emit(decl_info.init_id,
                               AssociatedConstantDefaultNotConstant);
      } else {
        auto& assoc_const =
            context.associated_constants().Get(decl.assoc_const_id);
        assoc_const.default_value_id = default_value_id;
      }
    }
  } else if (is_default) {
    CARBON_DIAGNOSTIC(AssociatedConstantDefaultWithoutValue, Error,
                      "`default` associated constant must have a value");
    context.emitter().Emit(node_id, AssociatedConstantDefaultWithoutValue);
  }

  // Store the decl block on the declaration.
  decl.decl_block_id = context.inst_block_stack().Pop();
  ReplaceInstPreservingConstantValue(context, decl_info.pattern_id, decl);

  context.inst_block_stack().AddInstId(decl_info.pattern_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::LetElseId node_id) -> bool {
  // The initializer, then the initializer's solo node (either spelling), the
  // pattern root — exactly once, the root `EndRefutableBindingPattern` left
  // — and the introducer's solo node. The `Let` introducer STATE stays:
  // `LetElseDecl`'s modifier checks read it.
  if (!context.node_stack().PeekIs(Parse::NodeCategory::Expr) ||
      !(context.node_stack().PeekNextIs(Parse::NodeKind::LetInitializer) ||
        context.node_stack().PeekNextIs(
            Parse::NodeKind::VariableInitializer))) {
    // `let P else { ... }`: the design's grammar requires `= e`. Diagnose as a
    // `let` without an initializer and abort: the pattern's tombstones were
    // never armed, so the declaration cannot be completed.
    DiagnoseExpectedInitializerAfterLet(context, node_id);
    return false;
  }
  auto [init_node_id, init_id] = context.node_stack().PopExprWithNodeId();
  if (!context.node_stack()
           .PopAndDiscardSoloNodeIdIf<Parse::NodeKind::LetInitializer>()) {
    context.node_stack()
        .PopAndDiscardSoloNodeId<Parse::NodeKind::VariableInitializer>();
  }
  auto pattern_id = context.node_stack().PopPattern();
  context.node_stack()
      .PopAndDiscardSoloNodeId<Parse::NodeKind::LetElseIntroducer>();

  // The scrutinee gate (its diagnostics point at the initializer
  // expression), then the test pass (warning on an irrefutable pattern). The
  // tombstones stay live through the else block: the bindings are never
  // initialized on that path, so a use there diagnoses
  // `UsedBeforeInitialization`; `LetElseDecl` ends the initializer.
  auto scrutinee_id = CheckRefutableScrutinee(context, init_node_id, init_id,
                                              RefutableBindingScrutineeTodo);
  if (!scrutinee_id.has_value()) {
    return false;
  }
  auto test = EmitRefutableBindingTest(context, node_id, pattern_id,
                                       scrutinee_id, /*warn_irrefutable=*/true);
  if (!test) {
    return false;
  }

  // The `?` desugar's shape: test, the diverging (else) block emitted
  // first, the continuation (the success block) after it.
  auto then_block_id =
      AddDominatedBlockAndBranchIf(context, node_id, test->cond_id);
  auto else_block_id = AddDominatedBlockAndBranch(context, node_id);
  context.inst_block_stack().Pop();
  context.inst_block_stack().Push(else_block_id);
  context.region_stack().AddToRegion(else_block_id, node_id);

  // Park the pattern, the scrutinee and the test result in the case context,
  // which stays pushed until `LetElseDecl` runs the bind pass.
  auto& case_context = context.match_case_stack().back();
  case_context.pattern_id = pattern_id;
  case_context.scrutinee_id = scrutinee_id;
  case_context.let_else_test = *test;

  context.node_stack().Push(node_id, then_block_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::LetElseDeclId node_id) -> bool {
  auto [else_node_id, then_block_id] =
      context.node_stack().PopWithNodeId<Parse::NodeKind::LetElse>();

  // Divergence is the reachability predicate: the end of the else block must be
  // unreachable — every path through it ends in `return`, `break` or `continue`
  // (each of which ends its block and pushes an unreachable one). Diagnose and
  // proceed; the branch keeps the CFG well-formed either way.
  if (IsCurrentPositionReachable(context)) {
    CARBON_DIAGNOSTIC(LetElseBlockFallsThrough, Error,
                      "`else` block of a `let`-`else` declaration must not "
                      "complete normally; end it with `return`, `break`, or "
                      "`continue`");
    context.emitter().Emit(else_node_id, LetElseBlockFallsThrough);
  }
  AddInst<SemIR::Branch>(context, node_id, {.target_id = then_block_id});

  // Start emitting the success block: the only path that continues.
  context.inst_block_stack().Pop();
  context.inst_block_stack().Push(then_block_id);
  context.region_stack().AddToRegion(then_block_id, node_id);

  // The initializer is complete (the tombstones lift), and the bindings are
  // initialized here, in the enclosing scope; their objects live until the
  // end of that scope (`DeferCleanups` in the bind lanes, the `let` rule).
  context.full_pattern_stack().EndPatternInitializer();
  {
    const auto& case_context = context.match_case_stack().back();
    EmitRefutableBindingBind(context, node_id, case_context.pattern_id,
                             case_context.scrutinee_id,
                             *case_context.let_else_test);
  }
  context.full_pattern_stack().PopFullPattern();
  context.match_case_stack().pop_back();

  // Modifier checks, as `LetDecl` runs them (same calls, same order, same
  // mask), after the `returned` rejection: `returned` is filed under the
  // `Decl` modifier group, and the refutable `var` lane never reads it, so
  // without the rejection it would be silently dropped.
  auto introducer = context.decl_introducer_state_stack().innermost();
  if (introducer.modifier_set.HasAnyOf(KeywordModifierSet::Returned)) {
    CARBON_DIAGNOSTIC(ReturnedNotAllowedOnLetElse, Error,
                      "`returned` not allowed on a `let`-`else` declaration");
    context.emitter().Emit(introducer.modifier_node_id(ModifierOrder::Decl),
                           ReturnedNotAllowedOnLetElse);
    introducer.modifier_set.Remove(KeywordModifierSet::Returned);
  }
  auto parent_scope_inst =
      context.name_scopes()
          .GetInstIfValid(context.scope_stack().PeekNameScopeId())
          .second;
  CheckAccessModifiersOnDecl(context, introducer, parent_scope_inst);
  context.decl_introducer_state_stack().Pop<Lex::TokenKind::Let>();
  LimitModifiersOnDecl(
      context, introducer,
      KeywordModifierSet::Access | KeywordModifierSet::Interface);
  RequireDefaultFinalOnlyInInterfaces(context, introducer,
                                      SemIR::NameScopeId::None,
                                      /*is_definition=*/false);
  return true;
}

auto HandleParseNode(Context& context, Parse::VariableDeclId node_id) -> bool {
  auto decl_info =
      HandleDecl<Lex::TokenKind::Var, Parse::NodeKind::VariableIntroducer,
                 Parse::NodeKind::VariableInitializer>(context, node_id);

  LimitModifiersOnDecl(context, decl_info.introducer,
                       KeywordModifierSet::Access |
                           KeywordModifierSet::Returned |
                           KeywordModifierSet::Static);

  if (!ResolveAutoBindings(context, node_id, decl_info.pattern_id,
                           decl_info.init_id)) {
    return false;
  }
  LocalPatternMatch(context, node_id, decl_info.pattern_id, decl_info.init_id);

  auto pattern_block_id = context.pattern_block_stack().Pop();
  if (!InNonStaticFieldDecl(context)) {
    AddInst<SemIR::NameBindingDecl>(context, node_id,
                                    {.pattern_block_id = pattern_block_id});

    // Objects created in a name binding declaration live until the end of the
    // scope.
    context.scope_stack().DeferCleanups();
  }

  context.full_pattern_stack().PopFullPattern();
  context.decl_introducer_state_stack().Pop<Lex::TokenKind::Var>();
  return true;
}

}  // namespace Carbon::Check
