// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <algorithm>
#include <optional>

#include "toolchain/check/action.h"
#include "toolchain/check/call.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/return.h"
#include "toolchain/check/type.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/parse/typed_nodes.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// The check desugar of the postfix `?` operator (docs/design/error_handling.md,
// "Semantics and desugaring"). For `expr?` in a function returning `R`:
//
//   1. Pre-flight (`CheckQuestionPreflight`): every enclosing-context
//      requirement is diagnosed before the first inst is emitted.
//   2. `expr` is evaluated exactly once.
//   3. `expr.(Core.Try.Branch)()` produces a `Core.ControlFlow(C, B)`
//      carrier value, materialized as the dispatch scrutinee.
//   4. The carrier's discriminant is tested against `Break` (discriminant 1,
//      fixed by the prelude's alternative order), branching to a break block
//      with the continue block as the fall-through.
//   5. Break block: the `Break` payload is extracted (reference projection,
//      no copy), passed to `R.(Core.Try.FromBreak)` — the argument
//      conversion to `R`'s break type is an `ImplicitAs` error conversion,
//      applied by the ordinary call machinery — and the call result is
//      returned with the whole-function cleanup discharge every `return`
//      performs.
//   6. Continue block: the `Continue` payload, converted to a value, is the
//      value of `expr?`; expression checking resumes in the continue block
//      (the short-circuit `and`/`or` block-switch precedent). The break path
//      diverges, so no convergence argument is needed.
//
// The blocks do not depend on any type, so they are always part of the
// function's body. The type of the carrier can: in a template it is known only
// in a specific. What reads the carrier, the test in step 4 and the two
// extractions, is therefore an action.

namespace {
// What the pre-flight hands to the desugar on success.
struct QuestionPreflight {
  // The enclosing function's declared return type; `None` when the
  // pre-flight diagnosed (or found an already-diagnosed error).
  SemIR::TypeId return_type_id;
  // The `Core.Try` interface declaration, resolved once by the pre-flight —
  // a constant (`LookupNameInCore` resolves through constant values, adding
  // nothing to the scratch block), so the break path reuses it rather than
  // deriving the interface a second time.
  SemIR::InstId try_interface_id = SemIR::InstId::None;
};
}  // namespace

// Returns the alternative named `name_id` of `carrier_type_id`, the choice type
// that an action reads. Returns nullopt if that type is an error or has no
// representation because the type of a payload was rejected; both have been
// diagnosed. Any other type is a choice with that alternative: the signature of
// `Core.Try.Branch` says so, and its call has completed the type.
static auto LookupCarrierAlternative(Context& context,
                                     SemIR::TypeId carrier_type_id,
                                     SemIR::NameId name_id)
    -> std::optional<SemIR::ChoiceAlternative> {
  if (carrier_type_id == SemIR::ErrorInst::TypeId) {
    return std::nullopt;
  }
  auto class_type = context.types().GetAs<SemIR::ClassType>(carrier_type_id);
  const auto& class_info = context.classes().Get(class_type.class_id);
  if (class_info.GetObjectRepr(context.sem_ir(), class_type.specific_id) ==
      SemIR::ErrorInst::TypeId) {
    return std::nullopt;
  }
  auto alternative = LookupChoiceAlternative(context, carrier_type_id, name_id);
  CARBON_CHECK(alternative, "No alternative {0} in the result of `Branch`",
               name_id);
  return alternative;
}

auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::ChoiceAlternativeTestAction action) -> SemIR::InstId {
  auto type_id = context.insts().Get(action.base_id).type_id();
  auto alternative = LookupCarrierAlternative(context, type_id, action.name_id);
  if (!alternative) {
    return SemIR::ErrorInst::InstId;
  }
  auto disc_type_id = GetChoiceDiscriminantType(context, type_id);
  CARBON_CHECK(disc_type_id, "Choice with one alternative");
  return EmitChoiceDiscriminantTest(context, loc_id, action.base_id,
                                    *disc_type_id, alternative->index);
}

// The accesses are reference projection — the bind-pass shape from
// handle_match.cpp's payload arms — so no choice value is copied; the final
// value conversion copies the scalar element only.
auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::ChoicePayloadAction action) -> SemIR::InstId {
  auto type_id = context.insts().Get(action.base_id).type_id();
  auto alternative = LookupCarrierAlternative(context, type_id, action.name_id);
  if (!alternative) {
    return SemIR::ErrorInst::InstId;
  }
  auto tuple_id = EmitChoicePayloadFieldAccess(
      context, loc_id, action.base_id, alternative->payload_field_index);
  auto tuple_type = context.types().GetAs<SemIR::TupleType>(
      context.insts().Get(tuple_id).type_id());
  auto element_type_inst_ids =
      context.inst_blocks().Get(tuple_type.type_elements_id);
  CARBON_CHECK(element_type_inst_ids.size() == 1, "Payload with {0} parameters",
               element_type_inst_ids.size());
  auto element_id = AddInst<SemIR::TupleAccess>(
      context, loc_id,
      {.type_id = context.types().GetTypeIdForTypeInstId(
           context.types().GetAsTypeInstId(element_type_inst_ids.front())),
       .tuple_id = tuple_id,
       .index = SemIR::ElementIndex(0)});
  return ConvertToValueExpr(context, element_id);
}

// Appends to `pending` the objects that `operand_ids` have made: the operands
// that are initializing expressions, or can be in a specific, and such elements
// of literals. Leaves out an object whose destruction does nothing.
static auto AppendPendingObjects(Context& context,
                                 llvm::ArrayRef<SemIR::InstId> operand_ids,
                                 SemIR::InstId lhs_id,
                                 llvm::SmallVectorImpl<PendingObject>& pending)
    -> void {
  llvm::SmallVector<SemIR::InstId> worklist(llvm::reverse(operand_ids));
  while (!worklist.empty()) {
    auto inst_id = worklist.pop_back_val();
    if (auto literal =
            context.insts().TryGetAs<SemIR::AnyCompoundLiteral>(inst_id)) {
      // Like the enclosing operand, its elements are converted after the exit.
      context.literal_operands().Erase(inst_id);
      llvm::append_range(
          worklist,
          llvm::reverse(context.inst_blocks().Get(literal->elements_id)));
      continue;
    }
    auto category = SemIR::GetExprCategory(context.sem_ir(), inst_id);
    if (category == SemIR::ExprCategory::Dependent ||
        (SemIR::IsInitializerCategory(category) &&
         !HasTrivialDestruction(context,
                                context.insts().GetLocIdForDesugaring(inst_id),
                                context.insts().Get(inst_id).type_id())
              .value_or(true))) {
      pending.push_back({.init_id = inst_id, .lhs_id = lhs_id});
    }
  }
}

// Returns the evaluated operands of a call or a literal that is not finished,
// whose arguments or elements are the list at `list_depth`. `callee_id` is the
// callee of a call, and otherwise `None`. It holds the object of a compound
// member access that names a method, as in `F().(I.G)(o?)`. If the callee
// depends on a template parameter, only the specific knows whether it holds
// such an object, so the callee itself is an operand. Converting it to a value
// or reference in the specific materializes the object of a bound method
// (`MaterializeBoundMethodObject`), or the callee itself if it is an
// initializing expression, and makes nothing for any other callee, whose
// temporaries already have cleanups.
static auto GetOpenOperands(Context& context, SemIR::InstId callee_id,
                            int list_depth)
    -> llvm::SmallVector<SemIR::InstId> {
  llvm::SmallVector<SemIR::InstId> operand_ids;
  if (callee_id.has_value()) {
    if (auto bound_method = SemIR::TryGetCalleeAsBoundMethod(
            context.sem_ir(), callee_id, SemIR::SpecificId::None)) {
      operand_ids.push_back(bound_method->object_id);
    } else if (SemIR::GetExprCategory(context.sem_ir(), callee_id) ==
               SemIR::ExprCategory::Dependent) {
      operand_ids.push_back(callee_id);
    }
  }
  llvm::append_range(
      operand_ids,
      context.param_and_arg_refs_stack().PeekBlockContents(list_depth));
  return operand_ids;
}

// Describes the early return of the `?` that is being checked. The node stack
// holds the evaluated operands of an unfinished expression, and a list for the
// arguments of a call or the elements of a literal. The callee of a call can
// hold an object too. Any other one has been converted, and has a cleanup.
//
// What was evaluated last before the operand of the `?` is one of these
// instructions too, or the callee of an open call. That tells the temporaries
// of the operand itself, which come later, from the others. They have to
// outlive the call of `FromBreak`, because the payload of `Break` can refer to
// them. The operand cannot name a temporary of an expression around it.
static auto GetEarlyReturn(Context& context) -> EarlyReturn {
  EarlyReturn early_return;
  auto set_last = [&](SemIR::InstId inst_id) {
    if (inst_id.has_value()) {
      early_return.last_index = std::max(early_return.last_index,
                                         context.insts().GetRawIndex(inst_id));
    }
  };

  // An open call or literal with its operands, or the operand of an operator.
  struct OpenNode {
    Parse::NodeKind kind;
    llvm::SmallVector<SemIR::InstId> operand_ids;
  };
  llvm::SmallVector<OpenNode> open_nodes;
  int list_depth = 0;
  bool in_return = false;
  context.node_stack().VisitFromTop(
      [&](Parse::NodeKind kind, SemIR::InstId inst_id) {
        set_last(inst_id);
        switch (kind) {
          case Parse::NodeKind::CallExprStart:
          case Parse::NodeKind::StructLiteralStart:
          case Parse::NodeKind::TupleLiteralStart:
            open_nodes.push_back(
                {kind, GetOpenOperands(context, inst_id, list_depth++)});
            return true;
          case Parse::NodeKind::IfExprIf:
          case Parse::NodeKind::IfExprThen:
          case Parse::NodeKind::ShortCircuitOperandAnd:
          case Parse::NodeKind::ShortCircuitOperandOr:
            // What these hold is a value, or was evaluated on another path.
            open_nodes.push_back({kind, {}});
            return true;
          default:
            if (kind.category().HasAnyOf(Parse::NodeCategory::Expr)) {
              open_nodes.push_back({kind, {inst_id}});
              return true;
            }
            in_return = kind == Parse::NodeKind::ReturnStatementStart;
            // Within an expression, there are only names of fields besides.
            return kind.category().HasAnyOf(Parse::NodeCategory::MemberName);
        }
      });

  // From the outermost node in. The elements of a literal are initialized where
  // the literal is, and so are those of the literals in it.
  auto lhs_id = SemIR::InstId::None;
  for (const auto& [kind, operand_ids] : llvm::reverse(open_nodes)) {
    if (kind != Parse::NodeKind::StructLiteralStart &&
        kind != Parse::NodeKind::TupleLiteralStart) {
      in_return = false;
      lhs_id = SemIR::InstId::None;
    }
    AppendPendingObjects(context, operand_ids, lhs_id, early_return.pending);
    if (in_return && !early_return.pending.empty()) {
      early_return.first_part_index =
          GetCleanupIndex(context, early_return.pending.front().init_id);
    }
    llvm::for_each(operand_ids, set_last);
    // This exit destroys only what exists now, so convert these after it.
    for (auto operand_id : operand_ids) {
      context.operand_ends().Erase(operand_id);
    }
    // Only a durable reference can be assigned to.
    if (kind.category().HasAnyOf(Parse::NodeCategory::Expr)) {
      auto category =
          SemIR::GetExprCategory(context.sem_ir(), operand_ids.front());
      if (category == SemIR::ExprCategory::DurableRef ||
          category == SemIR::ExprCategory::Dependent) {
        lhs_id = operand_ids.front();
      }
    }
  }
  return early_return;
}

// Diagnoses the enclosing-context requirements of `?` before any inst is
// emitted: a function scope, straight-line body position (no captured
// expression region), a declared initializing-form return type, no
// `returned var` in scope, and a return type implementing `Core.Try`. Returns
// the declared return type (plus the resolved `Core.Try` interface) on success,
// and a `None` return type after diagnosing — or, for already-diagnosed error
// recovery, silently.
static auto CheckQuestionPreflight(Context& context,
                                   Parse::PostfixOperatorQuestionId node_id)
    -> QuestionPreflight {
  // `?` targets the innermost enclosing function's declared return type.
  // File scope and global initializers have no function scope.
  if (!context.scope_stack().IsInFunctionScope()) {
    CARBON_DIAGNOSTIC(QuestionOutsideFunction, Error,
                      "`?` can only be used inside a function body");
    context.emitter().Emit(node_id, QuestionOutsideFunction);
    return {.return_type_id = SemIR::TypeId::None};
  }

  // The region-position policy: the desugar emits a `ReturnExpr` terminator
  // plus multi-block CFG, which captured expression regions — `case` guards,
  // `case` expression patterns, and binding type expressions — do not support
  // (their splice consumers assume branch-terminated, single-exit regions). The
  // function body is region depth 1 and every captured region nests above it,
  // so a depth greater than 1 is diagnosed and rejected up front. Ordinary
  // statement, argument, and initializer positions run at depth 1 and are
  // unaffected.
  // A `case` guard is checked inline in the arm's body block, with no captured
  // region, so the depth test below does not cover it. The ban is kept
  // deliberately: allowing `?` in case guards is a language design decision,
  // not a side effect of the order of binding, and this keeps `case` and
  // `default` guards symmetric (`default` guards still capture a region). A
  // guarded case arm's context carries `else_block_id` for exactly the span of
  // guard checking.
  bool in_case_guard =
      !context.match_case_stack().empty() &&
      context.match_case_stack().back().else_block_id.has_value();
  // The body of a statement pack expansion is a region of its own, nested in
  // the function body's, that holds the blocks its control flow adds; it is a
  // body position, not a captured region.
  int body_region_depth = 1;
  if (!context.pack_expansion_stack().empty() &&
      context.pack_expansion_stack().back().kind ==
          Context::PackExpansionScope::Kind::Statement) {
    ++body_region_depth;
  }
  if (in_case_guard || context.region_stack().depth() > body_region_depth) {
    CARBON_DIAGNOSTIC(QuestionInPatternContext, Error,
                      "`?` cannot be used inside a pattern, a `case` guard, "
                      "or a binding's type expression");
    context.emitter().Emit(node_id, QuestionInPatternContext);
    return {.return_type_id = SemIR::TypeId::None};
  }

  const auto& function = GetCurrentFunctionForReturn(context);
  // A return type that is still being deduced (`-> auto` or a terse `=>` body)
  // is not a declared one, and the function's return information must not be
  // queried while the deduction is pending (`GetDeclaredReturnType`
  // CHECK-fails), as return.cpp's own guards do.
  bool return_type_is_pending = function.has_pending_deduced_return_type();
  auto return_type_id = return_type_is_pending
                            ? SemIR::TypeId::None
                            : function.GetDeclaredReturnType(context.sem_ir());
  // No auto-return functions — `?` needs a declared return type to rebuild
  // through `FromBreak`.
  if (!return_type_id.has_value()) {
    CARBON_DIAGNOSTIC(QuestionNoDeclaredReturnType, Error,
                      "`?` requires the enclosing function to have a declared "
                      "return type that implements `Core.Try`");
    auto diag = context.emitter().Build(node_id, QuestionNoDeclaredReturnType);
    if (return_type_is_pending) {
      NoteReturnTypeIsDeduced(diag, function);
    } else {
      NoteNoReturnTypeProvided(diag, function);
    }
    diag.Emit();
    return {.return_type_id = SemIR::TypeId::None};
  }
  if (return_type_id == SemIR::ErrorInst::TypeId) {
    // Already diagnosed at the declaration.
    return {.return_type_id = SemIR::TypeId::None};
  }

  // The break path returns through `BuildReturnWithExpr`'s `InitForm` path
  // (`InitializeExisting(..., for_return=true)`); `ref`-form and
  // symbolic-form returns are rejected up front rather than surfacing a
  // conversion failure deep in the return machinery.
  auto return_form_id = function.GetDeclaredReturnForm(context.sem_ir());
  if (return_form_id == SemIR::ErrorInst::InstId) {
    // Already diagnosed at the declaration.
    return {.return_type_id = SemIR::TypeId::None};
  }
  if (!return_form_id.has_value() ||
      !context.insts().Is<SemIR::InitForm>(return_form_id)) {
    // The two non-`InitForm` shapes are `RefForm` (`-> ref T`, or a concrete
    // `->?` form expression evaluating to a `ref` form) and
    // `SymbolicBinding` (a symbolic form, `->? Fm`); the message names both.
    CARBON_DIAGNOSTIC(QuestionNonInitReturnForm, Error,
                      "`?` cannot be used in a function whose return uses a "
                      "`ref` form or a symbolic form");
    auto diag = context.emitter().Build(node_id, QuestionNonInitReturnForm);
    if (function.return_form_inst_id.has_value()) {
      NoteReturnForm(diag, function);
    }
    diag.Emit();
    return {.return_type_id = SemIR::TypeId::None};
  }

  // A `returned var` in scope commandeers returning: `return <expr>;` is
  // unavailable while one is in flight (return.cpp's
  // ReturnExprWithReturnedVar), and the break path returns through exactly
  // that initializing-expression form. Rejected here so `?` never reaches
  // `BuildReturnWithExpr` mid-desugar with CFG already emitted.
  if (auto returned_var_id = context.scope_stack().GetReturnedVar();
      returned_var_id.has_value()) {
    CARBON_DIAGNOSTIC(QuestionInReturnedVarScope, Error,
                      "`?` cannot be used in the scope of a `returned var`; "
                      "`?` returns through an initializing expression");
    auto diag = context.emitter().Build(node_id, QuestionInReturnedVarScope);
    NoteReturnedVar(diag, returned_var_id);
    diag.Emit();
    return {.return_type_id = SemIR::TypeId::None};
  }

  // The return-type `Try` witness pre-flight: `FromBreak` has no `self`, so the
  // break path's compound access takes the non-instance branch, which never
  // consults the missing-impl diagnostic hook — without this check a non-`Try`
  // return type would surface as a note-less facet-conversion failure at the
  // `FromBreak` access. The lookup runs in a discarded scratch block: only the
  // yes/no answer is used here (the break path re-derives the witness through
  // its own compound access), and constants persist independently, so the
  // pre-flight emits nothing.
  auto implicit_loc_id =
      context.insts().GetLocIdForDesugaring(SemIR::LocId(node_id));
  context.inst_block_stack().Push();
  // The lookup can synthesize symbolic instructions (`Converted`,
  // `FacetAccessType`, ...) that are dropped with the scratch block; push a
  // fresh generic region so they are not also registered in an enclosing
  // generic's eval region — otherwise `?` in a generic body would leave the
  // eval region referring to instructions in no body block (the
  // DeduceImplArguments precedent, deduce.cpp: "We also need to avoid adding
  // those dropped instructions to any enclosing generic").
  context.generic_region_stack().Push({.generic_id = SemIR::GenericId::None});
  auto try_interface_id =
      LookupNameInCore(context, implicit_loc_id, CoreIdentifier::Try);
  auto try_facet_type = ExprAsType(context, implicit_loc_id, try_interface_id,
                                   /*diagnose=*/false);
  bool errored = try_facet_type.type_id == SemIR::ErrorInst::TypeId;
  bool implements_try = false;
  if (!errored) {
    auto lookup_result = LookupImplWitness(
        context, SemIR::LocId(node_id),
        context.types().GetConstantId(return_type_id),
        try_facet_type.type_id.AsConstantId(), /*diagnose=*/false);
    errored = lookup_result.has_error_value();
    implements_try = !errored && lookup_result.has_value();
  }
  context.generic_region_stack().Pop();
  context.inst_block_stack().PopAndDiscard();
  if (errored) {
    // Already diagnosed.
    return {.return_type_id = SemIR::TypeId::None};
  }
  if (!implements_try) {
    // The lookup may have grown the function store; re-fetch rather than
    // holding `function` across it.
    const auto& current_function = GetCurrentFunctionForReturn(context);
    CARBON_DIAGNOSTIC(QuestionReturnTypeNotTry, Error,
                      "return type {0} of the enclosing function does not "
                      "implement `Core.Try`",
                      InstIdAsType);
    auto diag = context.emitter().Build(node_id, QuestionReturnTypeNotTry,
                                        current_function.return_type_inst_id);
    NoteReturnType(diag, current_function);
    diag.Emit();
    return {.return_type_id = SemIR::TypeId::None};
  }
  return {.return_type_id = return_type_id,
          .try_interface_id = try_interface_id};
}

auto HandleParseNode(Context& context, Parse::PostfixOperatorQuestionId node_id)
    -> bool {
  auto operand_id = context.node_stack().PopExpr();
  if (operand_id == SemIR::ErrorInst::InstId) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  // A catching C++ call (`Cpp.f()?`, docs/design/error_handling.md "Catching
  // imports") records its result so the break path below can name the C++
  // callee when the enclosing function's break type rejects `Cpp.Exception`.
  auto catching_callee_id = SemIR::FunctionId::None;
  if (auto catching_call =
          context.cpp_catching_call_results().Lookup(operand_id)) {
    catching_callee_id = catching_call.value();
  }

  // Step 1: everything is diagnosed before the first inst exists.
  auto preflight = CheckQuestionPreflight(context, node_id);
  auto return_type_id = preflight.return_type_id;
  if (!return_type_id.has_value()) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }

  // Step 2: evaluate the operand exactly once, as a value or reference.
  // Symbolic operand types are NOT gated: a symbolic CHOICE carrier specific is
  // destroyable through `GetClassDestroyFormat`'s choice clause
  // (custom_witness.cpp), so the carrier temporary's standard cleanup discharge
  // — the same one a `var` or a match scrutinee temporary of this type gets —
  // resolves. An
  // operand that is itself a temporary of a bare symbolic-binding type
  // diagnoses the ordinary missing-`Core.Destroy` error, exactly like any other
  // symbolic non-choice temporary — no `?` carve-out in either direction
  // (pinned by fail_question_generic.carbon's
  // fail_symbolic_temporary_uniformity subfile).
  operand_id = ConvertToValueOrRefExpr(context, operand_id);

  // Step 3: `operand.(Core.Try.Branch)()`. `Branch` has `self`, so the
  // compound access takes the instance branch, where the missing-impl hook
  // is live. The interface signature guarantees the call's type is a
  // `Core.ControlFlow(C, B)` specific with the impl's associated constants
  // substituted; the desugar reads `C` and `B` off that type below, never
  // off the witness directly.
  auto branch_call_id = BuildUnaryOperator(
      context, node_id,
      {.interface_name = CoreIdentifier::Try,
       .op_name = CoreIdentifier::Branch},
      operand_id, /*diagnose=*/true, [&] {
        CARBON_DIAGNOSTIC(QuestionOperandNotTry, Error,
                          "operand of `?` has type {0}, which does not "
                          "implement `Core.Try`",
                          TypeOfInstId);
        return context.emitter().Build(node_id, QuestionOperandNotTry,
                                       operand_id);
      });
  if (branch_call_id == SemIR::ErrorInst::InstId) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  auto carrier_id = ConvertToValueOrRefExpr(context, branch_call_id);

  // Step 4: test the discriminant against `Break` (discriminant 1, fixed by
  // the prelude's Continue-then-Break declaration order) and branch. The
  // break block is the taken edge; the continue block is the fall-through.
  auto continue_name_id =
      SemIR::NameId::ForIdentifier(context.identifiers().Add("Continue"));
  auto break_name_id =
      SemIR::NameId::ForIdentifier(context.identifiers().Add("Break"));
  auto cond_id = HandleAction<SemIR::ChoiceAlternativeTestAction>(
      context, node_id,
      context.types().GetTypeInstId(
          GetSingletonType(context, SemIR::BoolType::TypeInstId)),
      {.type_id = SemIR::InstType::TypeId,
       .base_id = carrier_id,
       .name_id = break_name_id});
  if (cond_id == SemIR::ErrorInst::InstId) {
    context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
    return true;
  }
  auto break_block_id = AddDominatedBlockAndBranchIf(context, node_id, cond_id);
  auto continue_block_id = AddDominatedBlockAndBranch(context, node_id);

  // Step 5, the break block: extract the break payload, rebuild the return
  // type through `R.(Core.Try.FromBreak)`, and return early. The compound
  // access on the return type takes the non-instance branch under the
  // pre-flight's witness guarantee; the defensive `ErrorInst` bail is
  // retained, and `BuildReturnWithExpr` still terminates the block on that
  // path. The argument conversion in `PerformCall` is the `ImplicitAs` error
  // conversion; `BuildReturnWithExpr` forwards the initializing call result
  // into the return slot and destroys every object of the function that exists
  // (`AddReturnInstWithCleanups`). That includes each `PendingObject` of the
  // expressions around the `?`, such as an earlier argument in `F(MakeClass(),
  // expr?)`, but not a variable whose initializer holds the `?`. The
  // temporaries of the break block itself, such as the converted error, exist
  // only on this path, so the block has a cleanup scope of its own.
  auto early_return = GetEarlyReturn(context);
  context.inst_block_stack().Pop();
  context.inst_block_stack().Push(break_block_id);
  context.region_stack().AddToRegion(break_block_id, node_id);
  BeginConditionalExprOperand(context);
  // A C++ exception that is thrown in place of the `?` destroys the temporaries
  // of its operand before the finished parts of a returned literal. Here they
  // are destroyed after the call of `FromBreak`; see `GetEarlyReturn`.
  AddEarlyReturnCleanups(context, SemIR::LocId(node_id), early_return,
                         /*before_result=*/true);
  {
    auto break_value_id = HandleAction<SemIR::ChoicePayloadAction>(
        context, node_id, SemIR::TypeInstId::None,
        {.type_id = SemIR::InstType::TypeId,
         .base_id = carrier_id,
         .name_id = break_name_id});
    auto implicit_loc_id =
        context.insts().GetLocIdForDesugaring(SemIR::LocId(node_id));
    // `Core.Try` was already resolved (to a constant) by the pre-flight;
    // reuse it rather than deriving the interface a second time.
    auto from_break_decl_id = PerformMemberAccess(
        context, implicit_loc_id, preflight.try_interface_id,
        context.core_identifiers().AddNameId(CoreIdentifier::FromBreak));
    // For a catching C++ call, a failed conversion of the `Cpp.Exception` break
    // payload to the return type's break type gets a label naming the callee.
    Diagnostics::ContextScope diagnostic_context(
        &context.emitter(), [&](auto& builder) {
          if (!catching_callee_id.has_value()) {
            return;
          }
          CARBON_DIAGNOSTIC_LABEL(
              QuestionCppCatchingImportNote,
              "in propagation of an exception thrown by C++ function `{0}` as "
              "`Cpp.Exception` here",
              SemIR::NameId);
          builder.Attach(node_id, QuestionCppCatchingImportNote,
                         context.functions().Get(catching_callee_id).name_id);
        });
    auto bound_from_break_id = PerformCompoundMemberAccess(
        context, SemIR::LocId(node_id),
        context.types().GetTypeInstId(return_type_id), from_break_decl_id);
    auto return_value_id = SemIR::ErrorInst::InstId;
    if (bound_from_break_id != SemIR::ErrorInst::InstId) {
      return_value_id =
          PerformCall(context, SemIR::LocId(node_id), bound_from_break_id,
                      {break_value_id}, /*is_desugared=*/true);
    }
    BuildReturnWithExpr(context, SemIR::LocId(node_id), return_value_id,
                        early_return);
  }
  EndReturningExprOperand(context);

  // Step 6, the continue block: the extracted continue payload is the value
  // of `expr?`, and checking of the enclosing expression resumes here.
  context.inst_block_stack().Pop();
  context.inst_block_stack().Push(continue_block_id);
  context.region_stack().AddToRegion(continue_block_id, node_id);
  auto value_id = HandleAction<SemIR::ChoicePayloadAction>(
      context, node_id, SemIR::TypeInstId::None,
      {.type_id = SemIR::InstType::TypeId,
       .base_id = carrier_id,
       .name_id = continue_name_id});
  context.node_stack().Push(node_id, value_id);
  return true;
}

}  // namespace Carbon::Check
