// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CONTEXT_H_
#define CARBON_TOOLCHAIN_CHECK_CONTEXT_H_

#include <optional>
#include <string>
#include <utility>

#include "common/map.h"
#include "common/ostream.h"
#include "common/set.h"
#include "llvm/ADT/STLFunctionalExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/base/canonical_value_store.h"
#include "toolchain/base/int.h"
#include "toolchain/base/stable_stack.h"
#include "toolchain/base/value_store.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/decl_introducer_state.h"
#include "toolchain/check/decl_name_stack.h"
#include "toolchain/check/deferred_definition_worklist.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/full_pattern_stack.h"
#include "toolchain/check/generic_region_stack.h"
#include "toolchain/check/global_init.h"
#include "toolchain/check/identified_facet_type.h"
#include "toolchain/check/inst_block_stack.h"
#include "toolchain/check/node_stack.h"
#include "toolchain/check/operand_end.h"
#include "toolchain/check/param_and_arg_refs_stack.h"
#include "toolchain/check/region_stack.h"
#include "toolchain/check/require_impls_stack.h"
#include "toolchain/check/scope_stack.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/parse/tree.h"
#include "toolchain/parse/tree_and_subtrees.h"
#include "toolchain/sem_ir/declared_facet_type.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/name_scope.h"
#include "toolchain/sem_ir/observe.h"
#include "toolchain/sem_ir/specific_interface.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Context stored during check.
//
// This file stores state, and members objects may provide an API. Other files
// may also have helpers that operate on Context. To keep this file manageable,
// please put logic into other files.
//
// For example, consider the API for functions:
// - `context.functions()`: Exposes storage of `SemIR::Function` objects.
// - `toolchain/check/function.h`: Contains helper functions which use
//   `Check::Context`.
// - `toolchain/sem_ir/function.h`: Contains helper functions which only need
//   `SemIR` objects, for which it's helpful not to depend on `Check::Context`
//   (for example, shared with lowering).
class Context {
 public:
  // Stores references for work.
  explicit Context(DiagnosticEmitterBase* emitter,
                   Parse::GetTreeAndSubtreesFn tree_and_subtrees_getter,
                   SemIR::File* sem_ir, int imported_ir_count,
                   int total_ir_count, llvm::raw_ostream* vlog_stream,
                   bool mangle_string_fingerprint = false);

  // Marks an implementation TODO. Always returns false.
  auto TODO(SemIR::LocId loc_id, std::string label) -> bool;
  auto TODO(SemIR::InstId loc_inst_id, std::string label) -> bool;

  // Runs verification that the processing cleanly finished.
  auto VerifyOnFinish() const -> void;

  // Prints information for a stack dump.
  auto PrintForStackDump(llvm::raw_ostream& output) const -> void;

  // Get the Lex::TokenKind of a node for diagnostics.
  auto token_kind(Parse::NodeId node_id) -> Lex::TokenKind {
    return tokens().GetKind(parse_tree().node_token(node_id));
  }

  auto emitter() -> DiagnosticEmitterBase& { return *emitter_; }

  auto parse_tree_and_subtrees() -> const Parse::TreeAndSubtrees& {
    return tree_and_subtrees_getter_();
  }

  auto sem_ir() -> SemIR::File& { return *sem_ir_; }
  auto sem_ir() const -> const SemIR::File& { return *sem_ir_; }

  auto cpp_context() -> CppContext* { return cpp_context_.get(); }

  // TODO: Remove this and pass the C++ context to the constructor.
  auto set_cpp_context(std::unique_ptr<CppContext> cpp_context) {
    CARBON_CHECK(!cpp_context_ || !cpp_context, "Already have a C++ context");
    cpp_context_ = std::move(cpp_context);
  }

  // Convenience functions for major phase data.
  auto parse_tree() const -> const Parse::Tree& {
    return sem_ir_->parse_tree();
  }
  auto tokens() const -> const Lex::TokenizedBuffer& {
    return parse_tree().tokens();
  }

  auto vlog_stream() -> llvm::raw_ostream* { return vlog_stream_; }

  auto node_stack() -> NodeStack& { return node_stack_; }

  auto inst_block_stack() -> InstBlockStack& { return inst_block_stack_; }
  auto pattern_block_stack() -> InstBlockStack& { return pattern_block_stack_; }

  auto param_and_arg_refs_stack() -> ParamAndArgRefsStack& {
    return param_and_arg_refs_stack_;
  }

  auto args_type_info_stack() -> InstBlockStack& {
    return args_type_info_stack_;
  }

  auto struct_type_fields_stack() -> ArrayStack<SemIR::StructTypeField>& {
    return struct_type_fields_stack_;
  }

  auto field_decls_stack() -> ArrayStack<SemIR::InstId>& {
    return field_decls_stack_;
  }

  auto friend_scopes_stack() -> ArrayStack<SemIR::ConstantId>& {
    return friend_scopes_stack_;
  }

  auto require_impls_stack() -> RequireImplsStack& {
    return require_impls_stack_;
  }

  auto observe_stack() -> ArrayStack<SemIR::ObserveId>& {
    return observe_stack_;
  }

  // The `observe` declarations that were confirmed where they were declared,
  // so impl lookup uses them while the scope they are in is active, with that
  // scope's index.
  auto confirmed_observes() -> Map<SemIR::ObserveId, ScopeIndex>& {
    return confirmed_observes_;
  }

  auto decl_name_stack() -> DeclNameStack& { return decl_name_stack_; }

  auto decl_introducer_state_stack() -> DeclIntroducerStateStack& {
    return decl_introducer_state_stack_;
  }

  auto scope_stack() -> ScopeStack& { return scope_stack_; }

  // Convenience functions for frequently-used `scope_stack` members.
  auto break_continue_stack()
      -> llvm::SmallVector<ScopeStack::BreakContinueScope>& {
    return scope_stack().break_continue_stack();
  }
  auto full_pattern_stack() -> FullPatternStack& {
    return scope_stack_.full_pattern_stack();
  }

  auto deferred_definition_worklist() -> DeferredDefinitionWorklist& {
    return deferred_definition_worklist_;
  }

  auto generic_region_stack() -> GenericRegionStack& {
    return generic_region_stack_;
  }

  auto vtable_stack() -> InstBlockStack& { return vtable_stack_; }

  auto exports() -> llvm::SmallVector<SemIR::InstId>& { return exports_; }

  auto extra_global_variables() -> llvm::SmallVector<SemIR::InstId>& {
    return extra_global_variables_;
  }

  using CheckIRToImportIRStore =
      FixedSizeValueStore<SemIR::CheckIRId, SemIR::ImportIRId>;
  auto check_ir_map() -> CheckIRToImportIRStore& { return check_ir_map_; }

  auto import_ir_constant_values()
      -> llvm::SmallVector<SemIR::ConstantValueStore, 0>& {
    return import_ir_constant_values_;
  }

  // The imported instructions and generics, for each import IR, that the test
  // of whether an imported entity is resolved for each instantiation
  // (`PerInstantiationWalk` in import_ref.cpp) has found to reach no action or
  // splice, so that the imports into a file walk each once. A generic is
  // recorded in `decls` once its declaration is found to reach none, and in
  // `types` once its declaration and definition are.
  struct PerInstantiationWalkCache {
    Set<std::pair<SemIR::ImportIRId, SemIR::InstId>> insts;
    Set<std::pair<SemIR::ImportIRId, SemIR::GenericId>> decls;
    Set<std::pair<SemIR::ImportIRId, SemIR::GenericId>> types;
  };
  auto per_instantiation_walk_cache() -> PerInstantiationWalkCache& {
    return per_instantiation_walk_cache_;
  }

  auto definitions_required_by_decl() -> llvm::SmallVector<SemIR::InstId>& {
    return definitions_required_by_decl_;
  }

  auto definitions_required_by_use()
      -> llvm::SmallVector<std::pair<SemIR::LocId, SemIR::SpecificId>>& {
    return definitions_required_by_use_;
  }

  auto global_init() -> GlobalInit& { return global_init_; }

  auto imports() -> llvm::SmallVector<SemIR::InstId>& { return imports_; }

  auto generated() -> llvm::SmallVector<SemIR::InstId>& { return generated_; }

  // Map from the IDs of binding patterns to the IDs of the corresponding
  // bindings, and related information. The binding insts must be created early,
  // well before we have a block to put them in, because they have to be added
  // to name lookup in case they are referenced later in the pattern. See
  // docs/check/pattern_matching.md for details.
  //
  // This is only populated for "ordinary" binding pattern insts, not insts
  // produced by constant evaluation, because the latter do not have a unique
  // identity, and cannot be referenced by name in any event.
  //
  // TODO: Consider putting this behind a narrower API to guard against emitting
  // multiple times.
  struct BindingPatternInfo {
    // The corresponding AnyBinding inst.
    SemIR::InstId bind_name_id;
    // The region of insts that computes the type of the binding.
    SemIR::ExprRegionId type_expr_region_id;
  };
  auto bind_name_map() -> Map<SemIR::InstId, BindingPatternInfo>& {
    return bind_name_map_;
  }

  // The catching C++ thunk declarations built for this file, keyed by the C++
  // callee they wrap. C++ declarations are per-file, so this is not a
  // `SemIR::Function` field.
  auto cpp_catching_thunk_decls() -> Map<SemIR::FunctionId, SemIR::InstId>& {
    return cpp_catching_thunk_decls_;
  }

  // The C++ functions built for this file that convert a pointer to a C++
  // class to a pointer to its base, keyed by the derived and base class types.
  // See `GetOrBuildCppUpcastFunction`.
  auto cpp_upcast_function_decls()
      -> Map<std::pair<SemIR::TypeId, SemIR::TypeId>, SemIR::InstId>& {
    return cpp_upcast_function_decls_;
  }

  // The results of catching C++ calls (`Core.Result(S, Cpp.Exception)` values
  // built by `PerformCppThunkCall`), mapped to the C++ callee, so that `?` can
  // name the callee when the enclosing function's break type rejects
  // `Cpp.Exception`.
  auto cpp_catching_call_results() -> Map<SemIR::InstId, SemIR::FunctionId>& {
    return cpp_catching_call_results_;
  }

  // During Choice typechecking, each alternative turns into a name binding on
  // the Choice type, but this can't be done until the full Choice type is
  // known. This represents each binding to be done at the end of checking the
  // Choice type.
  struct ChoiceDeferredBinding {
    Parse::NodeIdOneOf<Parse::ChoiceAlternativeListCommaId,
                       Parse::ChoiceDefinitionId>
        node_id;
    NameComponent name_component;
  };
  auto choice_deferred_bindings() -> llvm::SmallVector<ChoiceDeferredBinding>& {
    return choice_deferred_bindings_;
  }

  auto region_stack() -> RegionStack& { return region_stack_; }

  // The `MatchFirstDecl` and state of the `match_first` block that we are
  // currently checking.
  struct MatchFirstContext {
    SemIR::InstId decl_id;
    bool is_final;
    int block_size = 0;
  };
  auto match_first_context() -> std::optional<MatchFirstContext>& {
    return match_first_context_;
  }

  // Per-arm state of the `match` `case` pattern that we are currently
  // checking, pushed by `MatchCaseIntroducer` and popped by `MatchCase`. A
  // stack rather than a single optional because a case pattern's expression
  // can itself contain a `match` (for example inside a lambda). A guarded
  // `default` arm, which has a guard but no pattern, pushes a pattern-less
  // entry at `MatchCaseGuardIntroducer` and pops it at
  // `MatchGuardedDefault`, so the shared guard handling can record into it.
  struct MatchCaseContext {
    // The alternative that a case pattern's root alternative pattern
    // (`.Name` or `.Name(...)`) resolved to against the scrutinee's choice
    // type, from the choice's name-to-index metadata
    // (`SemIR::ChoiceAlternative`).
    struct Alternative {
      // The alternative's discriminant value.
      int32_t index;
      // The index of the alternative's payload tuple field within the
      // payload region, or -1 if the alternative stores no payload.
      int32_t payload_field_index = -1;
      // For a parenthesized alternative pattern, the `TuplePattern` holding
      // the payload subpatterns; `None` for the bare constant-alternative
      // spelling, whose pattern root is the designator's `ExprPattern`.
      SemIR::InstId payload_pattern_id = SemIR::InstId::None;
      // Whether the payload subpattern tree is wholly irrefutable (all
      // bindings, recursively through nested tuples): only then does an
      // unguarded arm cover its alternative for exhaustiveness — a payload
      // with expression subpatterns compares values and can fail
      // (docs/design/pattern_matching.md, "Refutability, overlap,
      // usefulness, and exhaustiveness"). `true` for a bare constant
      // alternative, which has no payload tree.
      bool payload_is_irrefutable = true;
    };

    // The refutable-binding driver's contract between its test pass and its
    // bind pass (refutable_binding.h): the arm's condition and the
    // classification of the checked pattern root. `match` reads the flags
    // for its usefulness and coverage recording; a `let`-`else` parks one
    // here (`let_else_test`) between its `else` and its close node.
    struct RefutableBindingTest {
      // The arm's bool condition (`ErrorInst` for an errored pattern). The
      // bind lanes gate on `cond_id != SemIR::ErrorInst::InstId`.
      SemIR::InstId cond_id;
      // The classification, exactly the flags the `match` case arm computes.
      // `match` feeds `is_binding_arm`, `is_irrefutable_var_arm`,
      // `is_irrefutable_tuple_arm` and `is_irrefutable_struct_arm` into
      // `has_irrefutable_arm`.
      bool is_binding_arm = false;
      // A `var` root over a wholly irrefutable subtree that is NOT a
      // `var`-wrapped alternative root (`is_var_alternative_arm` excludes
      // it: `IsIrrefutableMatchCasePattern` recurses through the `VarPattern`
      // into an all-binding payload, and marking such an arm irrefutable
      // would make a `match` exhaustive on one alternative).
      bool is_irrefutable_var_arm = false;
      bool is_irrefutable_tuple_arm = false;
      bool is_alternative_payload_arm = false;
      bool is_tuple_arm = false;
      bool is_struct_arm = false;
      bool is_irrefutable_struct_arm = false;
      // A `VarPattern` root wrapping the resolved alternative's payload root
      // (`var .Some(n: i32)`): tested through the alternative, bound through
      // the payload field ref with on-demand storage.
      bool is_var_alternative_arm = false;
      // The warn predicate for the pattern-condition and `let`-`else`
      // forms (`IrrefutablePatternAlwaysMatches`) — SEPARATE from the flags
      // above: for an alternative root it is "the choice has a single
      // alternative and the payload is irrefutable", which sets none of
      // them.
      bool is_irrefutable = false;
      // The resolved alternative, copied AFTER a pending alternative is
      // resolved: in `match` the case context is popped before the bind
      // pass, so the bind pass reads this copy.
      std::optional<Alternative> alternative;
    };

    // A root alternative pattern checked before its scrutinee (a pattern
    // condition or `let`-`else`, whose initializer follows the pattern):
    // resolved against the scrutinee's choice type by
    // `ResolvePendingAlternative` when the test pass runs.
    struct PendingAlternative {
      SemIR::NameId name_id;
      Parse::NodeId node_id;
      bool has_parens;
      SemIR::InstId root_id;  // the synthesized payload TuplePattern
      bool payload_is_irrefutable;
    };

    // The scrutinee's type, which the case pattern's root alternative
    // pattern (if any) resolves its name against — or `None` while the
    // scrutinee is not yet checked (a pattern condition or `let`-`else`
    // checks its pattern before its initializer; a root alternative pattern
    // is then recorded as `pending_alternative` and resolved at test time).
    SemIR::TypeId scrutinee_type_id;
    // The parse node the arm's context was pushed at — the
    // `MatchCaseIntroducer` for a case arm, or the `MatchCaseGuardIntroducer`
    // for a guarded `default` arm (which has no case introducer); the
    // `case`-pattern TODO diagnostics are pinned to it.
    Parse::NodeId introducer_node_id;
    // The inst that the pattern's root leading-dot designator resolved to in
    // the scrutinee's choice scope, if any (see `AlternativePattern` in
    // handle_match.cpp).
    SemIR::InstId designator_root_id = SemIR::InstId::None;
    // The resolved alternative for a root alternative pattern, if any.
    std::optional<Alternative> alternative;
    // The checked pattern root. Populated by `MatchCaseGuardIntroducer` when
    // the arm has a guard — the pattern is finished early because the arm's
    // test and bind passes run there, before the guard expression — and
    // otherwise by `MatchCase`.
    SemIR::InstId pattern_id = SemIR::InstId::None;
    // The guard's captured condition region, used by guarded `default` arms
    // ONLY: the guard expression converted to a bool value, which
    // `MatchGuardedDefault` splices into the arm's body block. A guarded
    // `case` arm captures no region — its guard is checked directly into
    // the arm's body block after the bind pass (see `else_block_id`), so
    // every binding the guard names is filled; a `default` arm has no
    // bindings, so the capture-and-splice lane has no use-before-fill
    // hazard there. `None` when the arm has no guard.
    SemIR::ExprRegionId guard_region_id = SemIR::ExprRegionId::None;
    // The `MatchCaseGuard` parse node for a guarded `default` arm, used as
    // the location of the guard's failure edge. `None` otherwise (a guarded
    // `case` arm branches at `MatchCaseGuard` itself, with the node in
    // hand).
    Parse::NodeId guard_node_id = Parse::NodeId::None;
    // For a guarded `case` arm, the else block the arm falls through to
    // when its pattern test or its guard fails. Set by
    // `MatchCaseGuardIntroducer`, which runs the arm's test and bind
    // passes before the guard expression is checked; `MatchCaseGuard`
    // branches on the guard to it, and `MatchCase` pushes it for the
    // handler chain. `None` for unguarded arms and for guarded `default`
    // arms (which keep the region lane above).
    SemIR::InstBlockId else_block_id = SemIR::InstBlockId::None;
    // A root alternative pattern awaiting its scrutinee's type; see
    // `scrutinee_type_id`. Consumed by the test pass.
    std::optional<PendingAlternative> pending_alternative;
    // The converted scrutinee and the test-pass result of a `let`-`else`,
    // parked by `LetElse` for the bind pass at `LetElseDecl` (the else block
    // is checked in between; the context stays pushed until then).
    SemIR::InstId scrutinee_id = SemIR::InstId::None;
    std::optional<RefutableBindingTest> let_else_test;
  };
  auto match_case_stack() -> llvm::SmallVector<MatchCaseContext>& {
    return match_case_stack_;
  }

  // Per-statement exhaustiveness state of the `match` statement that we are
  // currently checking, pushed by `MatchStatementStart` and popped by
  // `MatchStatement`. A stack because `match` statements nest — in an arm's
  // body, or in a lambda inside a case pattern's expression. Each `case` arm
  // records what its pattern covers when the arm's condition is emitted
  // (`MatchCase`); `MatchStatement` reads the accumulated coverage to decide
  // whether a `match` without a `default` arm is exhaustive.
  struct MatchStatementContext {
    // One node of a `case` arm's usefulness key: the arm's checked pattern
    // lowered to the value domain usefulness comparisons run over, one node per
    // pattern position, stored in preorder over the scrutinee's shape. Built by
    // `BuildMatchCaseUsefulnessKey` (pattern_match.h); compared slot-wise in
    // `EmitCaseArmTestAndBind` (handle_match.cpp).
    struct UsefulnessKeyNode {
      enum class Kind : uint8_t {
        // The position is covered by an irrefutable subtree — a value or
        // `ref` binding, a `var` wrapper over an irrefutable subtree, an
        // all-binding tuple, or an all-binding struct pattern (full-set or
        // subset+`_`) — matching every value of the position's type. Leaf:
        // whatever the subtree's internal structure, one `Wildcard` stands
        // for the whole position.
        Wildcard,
        // An integer expression leaf, keyed by its evaluated constant:
        // `IntId` canonicalizes by mathematical value
        // (toolchain/base/int.h), so `case 5` and `case 2 + 3` key equal
        // and comparison is by value, never source form. Leaf.
        IntConst,
        // A bool expression leaf, keyed by its evaluated constant value in
        // `index` — 0 for `false`, 1 for `true`, matching
        // `SemIR::BoolValue` and the `covered_alternatives` recording.
        // Comparison is by value, never source form, the same rule
        // `IntConst` follows. Leaf.
        BoolConst,
        // A choice-alternative root, keyed by the alternative's
        // discriminant index; `arity` payload subpattern slots follow in
        // preorder (zero for the bare `.Name` spelling).
        Alternative,
        // A tuple position; `arity` element slots follow in preorder.
        Tuple,
        // A struct position, NORMALIZED to the SCRUTINEE struct type's full
        // field set: `arity` is the scrutinee's field count, and one child
        // slot per scrutinee field follows in preorder, in the scrutinee's
        // canonical field order — the keyed subpattern where the pattern
        // names the field, a synthetic `Wildcard` where it does not (the
        // design's discard rule). The trailing `_` never enters the key:
        // comparison is by matched value set, never source form, so
        // `{.a = 1, _}` and `{.a = 1, .b = b: i32}` key identically on a
        // two-field scrutinee. Built by `BuildMatchCaseUsefulnessKey`
        // (pattern_match.cpp) from the scrutinee's own struct type — the
        // pattern's type is the subset and must never size the node.
        Struct,
      };

      Kind kind;
      // The evaluated constant's canonical integer value. `IntConst` only.
      IntId int_id = IntId::None;
      // The alternative's discriminant index (`Alternative`), or the bool
      // constant's value as 0/1 (`BoolConst`).
      int32_t index = -1;
      // The number of child slots following this node in preorder.
      // `Alternative`, `Tuple`, and `Struct` only; leaves have none.
      int32_t arity = 0;
      // The size of the position's closed domain, so the usefulness analysis
      // can tell when a set of constructors covers the type: the number of
      // alternatives of the choice type for `Alternative`, and 2 for a
      // `BoolConst` at a position of type `bool`. Zero means an open or
      // unknown domain, which constants never cover.
      int32_t domain = 0;
    };
    // A `case` arm's whole usefulness key: the key tree in preorder. Never
    // empty when the arm has a key at all.
    using UsefulnessKey = llvm::SmallVector<UsefulnessKeyNode>;

    // A recorded prior arm for the usefulness check.
    struct UsefulArm {
      UsefulnessKey key;
      // The arm's introducer node, where the covering-arm note attaches.
      Parse::NodeId introducer_node_id;
    };

    // The values of the scrutinee's closed domain covered by the unguarded
    // arms so far, in arm order, possibly with duplicates: the discriminant
    // values of the choice alternatives covered by alternative-pattern
    // arms, or — on a `bool` scrutinee — the bool constant values covered
    // by constant expression-pattern arms, as 0 for `false` and 1 for
    // `true` (`SemIR::BoolValue`; a statement has one scrutinee type, so
    // the two encodings cannot mix). Guarded arms record nothing:
    // exhaustiveness assumes every guard can evaluate to false
    // (docs/design/pattern_matching.md,
    // "Refutability, overlap, usefulness, and exhaustiveness").
    llvm::SmallVector<int32_t> covered_alternatives;
    // The UNGUARDED, non-error, not-diagnosed-dead `case` arms so far, in
    // arm order, each with its usefulness key: the context set later arms'
    // usefulness is checked against. Guarded arms are excluded — a prior
    // arm's guard is assumed to evaluate to false, the same rule
    // `covered_alternatives` applies — and an arm with no key records
    // nothing. An unguarded irrefutable arm's entry is an all-`Wildcard` key,
    // which carries the arm location `has_irrefutable_arm` does not; the bool
    // keeps its exhaustiveness role untouched.
    llvm::SmallVector<UsefulArm> useful_arms;
    // Whether an unguarded arm's pattern is irrefutable (a binding-pattern
    // root), covering every scrutinee value.
    bool has_irrefutable_arm = false;
    // Whether any arm's pattern contained an error. Coverage is then
    // unknowable, and exhaustiveness is not diagnosed on top of the arm's
    // own diagnostic.
    bool has_error_arm = false;
    // The tests share a value independent of the original storage, so a
    // failed guard cannot invalidate the results of earlier tests.
    bool has_scrutinee_copy = false;
    // A failed guard or expression pattern may change the scrutinee
    // between tests, making static coverage insufficient for control flow.
    bool may_invalidate_coverage = false;
    // The scrutinee is a value. A write to the object it was read from ends
    // the value's lifetime and makes a later test of it erroneous
    // (docs/design/values.md, "Value expressions"), so a failed guard or
    // expression pattern can change what a later test reads only in an
    // erroneous program.
    bool scrutinee_is_value = false;
    // A failed guard or expression pattern may change a value scrutinee's
    // object between tests in an erroneous program. Static coverage still
    // decides control flow, but the last test is kept and its failure edge
    // stops the program instead of entering the last arm.
    bool may_invalidate_coverage_erroneously = false;
    // A real path reaches the end of at least one arm.
    bool has_fallthrough_arm = false;
    // Entry before binding the last case's pattern, if static coverage can
    // justify entering it unconditionally.
    SemIR::InstBlockId last_case_body_id = SemIR::InstBlockId::None;
    // Whether the last case's pattern is irrefutable, so that its test can't
    // fail and its bindings read whatever the scrutinee holds.
    bool last_case_is_irrefutable = false;
  };
  auto match_statement_stack() -> llvm::SmallVector<MatchStatementContext>& {
    return match_statement_stack_;
  }

  // A pack expansion whose `...` has been checked but whose end has not
  // (docs/design/variadics.md, "Pack expansions"). Pack expansions do not nest
  // ("A pack expansion [...] cannot contain another pack expansion"), but the
  // stack lets a nested `...` be diagnosed and recovered from.
  struct PackExpansionScope {
    enum class Kind : uint8_t { Statement, Expr, Pattern };

    Kind kind;
    // The `...` that starts the expansion.
    Parse::NodeId start_node_id;
    // For a statement or expression: the block that holds the body, the
    // cleanup depth on entry, and the arity of the packs that the body's
    // each-names refer to, which is `None` until the first each-name. For a
    // pattern, `arity_id` is the arity of the packs that its binding's type
    // names, if any.
    SemIR::InstBlockId body_block_id = SemIR::InstBlockId::None;
    ScopeStack::CleanupScopeDepth cleanup_depth =
        ScopeStack::CleanupScopeDepth::None;
    SemIR::InstId arity_id = SemIR::InstId::None;
    // For a pattern: the binding pattern and binding of the pack's deduced
    // arity, and the each-name binding pattern that the body declares with the
    // pack's type, once checked. A pattern whose binding's type is an each-name
    // has that pack's arity and no arity binding of its own
    // (docs/design/variadics.md, "Explicit deduced arities").
    SemIR::InstId arity_pattern_id = SemIR::InstId::None;
    SemIR::InstId arity_binding_id = SemIR::InstId::None;
    SemIR::InstId each_binding_pattern_id = SemIR::InstId::None;
    SemIR::TypeId pack_type_id = SemIR::TypeId::None;
  };
  auto pack_expansion_stack() -> llvm::SmallVector<PackExpansionScope>& {
    return pack_expansion_stack_;
  }

  // The arity binding of each pack declared by an each-name binding in this
  // file, keyed by the pack's binding, which name lookup finds.
  auto pack_binding_arities() -> Map<SemIR::InstId, SemIR::InstId>& {
    return pack_binding_arities_;
  }

  // An ongoing impl lookup, used to ensure termination.
  struct ImplLookupStackEntry {
    SemIR::ConstantId query_self_const_id;
    SemIR::ConstantId query_facet_type_const_id;
    // The location of the impl being looked at for the stack entry.
    SemIR::InstId impl_loc = SemIR::InstId::None;
    // The impl being looked at for the stack entry, which the termination rule
    // compares.
    SemIR::ImplId impl_id = SemIR::ImplId::None;
    // The query that the impl at `impl_loc` is being looked at for. This can
    // differ from the query of the entry when the entry's facet type is made
    // of more than one interface, or has `where` constraints. The termination
    // rule compares these queries.
    SemIR::ConstantId impl_query_self_const_id = SemIR::ConstantId::None;
    SemIR::SpecificInterface impl_query_interface =
        SemIR::SpecificInterface::None;
    // TODO: If we make a proper stack class, we only need one `diagnosed_cycle`
    // field, which resets to false when the stack becomes empty.
    bool diagnosed_cycle = false;
  };
  auto impl_lookup_stack() -> llvm::SmallVector<ImplLookupStackEntry>& {
    return impl_lookup_stack_;
  }

  // A map from a (self, interface) pair to a final witness.
  using ImplLookupCacheKey =
      std::pair<SemIR::ConstantId, SemIR::SpecificInterfaceId>;
  using ImplLookupCacheMap = Map<ImplLookupCacheKey, SemIR::ConstantId>;
  auto impl_lookup_cache() -> ImplLookupCacheMap& { return impl_lookup_cache_; }

  // While an impl declaration fills its witness table, this fills an entry that
  // is read before it has a value, from its rewrite or else from the
  // interface's `default let`. It returns whether the entry now has a value.
  // See `AddImplWitnessForDeclaration`.
  using ImplWitnessEntryFiller = llvm::function_ref<
      auto(SemIR::InstId witness_table_id, SemIR::ElementIndex index)->bool>;
  auto impl_witness_entry_filler() -> std::optional<ImplWitnessEntryFiller>& {
    return impl_witness_entry_filler_;
  }

  auto impl_lookup_no_symbolic_final_lookups() -> int32_t& {
    return impl_lookup_no_symbolic_final_lookups_;
  }

  // A concrete lookup and its result, retained to diagnose conflicting impls
  // declared later in the file.
  struct PoisonedConcreteImplLookupQuery {
    // The location the LookupImplWitness originated from.
    SemIR::LocId loc_id;
    // The query for a witness of an impl for an interface.
    SemIR::LookupImplWitness query;
    // The resulting final witness, or `None` if the query found no impl.
    SemIR::ConstantId witness_id;
    // A union field relies only on the absence of a user-provided copy.
    bool ignore_core_impl = false;
  };
  auto poisoned_concrete_impl_lookup_queries()
      -> llvm::SmallVector<PoisonedConcreteImplLookupQuery>& {
    return poisoned_concrete_impl_lookup_queries_;
  }

  // A stack that tracks constraints from a `where` expression being checked.
  // The back of the stack is the currently checked `where` expression.
  struct WhereStackEntry {
    // A map from an ImplWitnessAccess on the LHS of a rewrite constraint to its
    // value on the RHS. Used during checking of a `where` expression to allow
    // constraints to access values from earlier constraints. The `Target` is
    // the contents of an ImplWitnessAccess for a rewrite constraint, without
    // encoding the specific witness type.
    struct Target {
      SemIR::ConstantId period_self;
      SemIR::SpecificInterfaceId interface;
      SemIR::ElementIndex index;
      auto operator==(const Target& /*rhs*/) const -> bool = default;
    };
    Map<Target, SemIR::InstId> rewrites;

    // A collection of `A impls B` facts known about the current `where`
    // expression being checked. Used to allow constraints to know about `impls`
    // relationships from earlier constraints.
    struct SelfImplsFacetType {
      SemIR::ConstantId self_const_id;
      SemIR::ConstantId facet_type_const_id;
    };
    llvm::SmallVector<SelfImplsFacetType> impls;

    SemIR::LocId loc_id;
  };

  auto where_stack() -> StableStack<WhereStackEntry, 4>& {
    return where_stack_;
  }

  auto binding_type_where_count() -> int32_t& {
    return binding_type_where_count_;
  }

  struct DeclaringImplDecl {
    SemIR::ConstantId self_id;
    SemIR::SpecificInterface specific_interface;
  };
  auto declaring_impl_decls() -> StableStack<DeclaringImplDecl, 1>& {
    return declaring_impl_decls_;
  }

  // A `require` naming a `template constraint`, of the interface implemented by
  // `impl_id`, whose self is the class or union `class_id` still being defined;
  // checked when that class's or union's definition ends.
  struct DeferredStructuralRequire {
    SemIR::ClassId class_id;
    SemIR::ImplId impl_id;
    SemIR::RequireImplsId require_id;
  };
  auto deferred_structural_requires()
      -> llvm::SmallVector<DeferredStructuralRequire>& {
    return deferred_structural_requires_;
  }

  // While not null, `CheckStructuralRequirements` defers the structural
  // requirements of a checked-symbolic self instead of rejecting them, counting
  // each deferral here. Set by deduction while it converts a checked-symbolic
  // argument for a `template` binding, which it then checks again in each
  // specific (deduce.cpp).
  auto structural_check_deferrals() -> int*& {
    return structural_check_deferrals_;
  }

  // The number of delayed actions being performed (`PerformDelayedAction`).
  // Such an action is performed in the resolution of a specific, so a
  // checked-symbolic self it meets is an argument of that specific, and the
  // specific for each concrete argument performs the action again:
  // `CheckStructuralRequirements` defers that self's structural requirements
  // instead of rejecting them, and no per-specific requirement is added for
  // them (deduce.cpp, convert.cpp).
  auto delayed_action_depth() -> int& { return delayed_action_depth_; }

  // The ends of the operands of unfinished calls. See `RecordOperandEnd`.
  auto operand_ends() -> Map<SemIR::InstId, OperandEnd>& {
    return operand_ends_;
  }

  // The operands of the call that is being built, until they are converted. See
  // `SetCallOperands`.
  auto call_operands() -> CallOperands& { return call_operands_; }

  // The slots are compiler bookkeeping. Only the original object has a
  // cleanup. The address is initialized only when the live flag is set.
  struct ConditionalCleanup {
    Parse::NodeId node_id;
    SemIR::InstId live_id;
    SemIR::InstId address_id = SemIR::InstId::None;
  };
  auto conditional_cleanups() -> Map<SemIR::InstId, ConditionalCleanup>& {
    return conditional_cleanups_;
  }

  // Hold finished arms apart from their siblings until the paths meet.
  // The outermost split dominates the eventual cleanup of every inner arm.
  struct ConditionalExpr {
    SemIR::InstBlockId split_id;
    llvm::SmallVector<SemIR::InstId, 0> setup;
    llvm::SmallVector<SemIR::InstId, 0> cleanups;
  };
  auto conditional_exprs() -> llvm::SmallVector<ConditionalExpr, 0>& {
    return conditional_exprs_;
  }

  // Call completion indices for storage registered by a pending block.
  // The storage instruction can precede the call that initializes it.
  auto cleanup_completion_indices() -> Map<SemIR::InstId, int32_t>& {
    return cleanup_completion_indices_;
  }

  // While a specific's eval block is evaluated, the temporaries that its
  // delayed actions made so far, by the action's instruction in the eval
  // block: a block of the instructions whose cleanups `MaybeAddCleanupForInst`
  // registered while the action was performed (`EndPerformDelayedAction`).
  // A `GuardTemporariesAction` in the same eval block can save their addresses
  // for a later `DestroyTemporariesAction`.
  // Owned by the evaluation (`TryEvalBlockForSpecific` and
  // `TryEvalPackIterationsForSpecific` in `eval.cpp`); null otherwise.
  struct DelayedActionCleanup {
    SemIR::InstBlockId objects_id;
    // The pointer slots, one per object in completion order, that a
    // conditional operand needs after its branch. A trivial object has no slot.
    SemIR::InstBlockId addresses_id = SemIR::InstBlockId::None;
  };
  using DelayedActionCleanups = Map<SemIR::InstId, DelayedActionCleanup>;
  auto delayed_action_cleanups() -> DelayedActionCleanups*& {
    return delayed_action_cleanups_;
  }

  // The specific, and the iteration if it iterates over a pack, that the
  // innermost delayed action being performed belongs to. A splice in the
  // template's body has its value there.
  struct DelayedActionSpecific {
    SemIR::SpecificId specific_id = SemIR::SpecificId::None;
    std::optional<uint64_t> pack_index = std::nullopt;
  };
  auto delayed_action_specific() -> DelayedActionSpecific& {
    return delayed_action_specific_;
  }

  auto eval_impl_lookup_to_identified_witness() -> int32_t& {
    return eval_impl_lookup_to_identified_witness_;
  }

  // Data about a form expression.
  //
  // TODO: consider moving this out of Context.
  struct FormExpr {
    static const FormExpr Error;
    static const FormExpr None;

    // The inst ID of the form expression itself. This is always an inst in the
    // AnyPrimitiveForm category.
    SemIR::InstId form_inst_id;
    // The inst ID of the form expression's type component.
    SemIR::TypeInstId type_component_inst_id;
    // The type ID corresponding to type_component_id.
    SemIR::TypeId type_component_id;
  };

  // Pushes form_expr onto the stack of return form declarations for in-progress
  // function declarations.
  //
  // Note: the "stack" currently can only have one element, but that restriction
  // can be relaxed if it becomes possible to have multiple pending return type
  // declarations.
  auto PushReturnForm(FormExpr form_expr) -> void {
    CARBON_CHECK(return_form_expr_ == std::nullopt,
                 "TODO: make form_expr_ a stack if necessary");
    return_form_expr_ = form_expr;
  }

  // Pops a FormExpr off the stack of return form declarations for in-progress
  // function declarations.
  auto PopReturnForm() -> FormExpr {
    CARBON_CHECK(return_form_expr_ != std::nullopt);
    return *std::exchange(return_form_expr_, std::nullopt);
  }

  struct ImplDefinitionStackEntry {
    SemIR::ImplId impl_id;
    SemIR::TypeInstId full_constraint_id;
    IdentifiedFacetTypeId identified_id;
  };
  auto PushImplDefinitionStart(ImplDefinitionStackEntry entry) -> void {
    impl_definition_stack_.push_back(entry);
  }
  auto PopImplDefinitionStart() -> ImplDefinitionStackEntry {
    return impl_definition_stack_.pop_back_val();
  }

  auto core_identifiers() -> CoreIdentifierCache& { return core_identifiers_; }

  auto access_context() -> SemIR::NameScopeId& { return access_context_; }

  auto identified_facet_types() -> IdentifiedFacetTypeStore& {
    return identified_facet_types_;
  }
  auto identified_facet_types() const -> const IdentifiedFacetTypeStore& {
    return identified_facet_types_;
  }

  // --------------------------------------------------------------------------
  // Directly expose SemIR::File data accessors for brevity in calls.
  // --------------------------------------------------------------------------

  auto identifiers() -> SharedValueStores::IdentifierStore& {
    return sem_ir().identifiers();
  }
  auto ints() -> SharedValueStores::IntStore& { return sem_ir().ints(); }
  auto reals() -> SharedValueStores::RealStore& { return sem_ir().reals(); }
  auto floats() -> SharedValueStores::FloatStore& { return sem_ir().floats(); }
  auto string_literal_values() -> SharedValueStores::StringLiteralStore& {
    return sem_ir().string_literal_values();
  }
  auto entity_names() -> SemIR::EntityNameStore& {
    return sem_ir().entity_names();
  }
  auto cpp_overload_sets() -> SemIR::CppOverloadSetStore& {
    return sem_ir().cpp_overload_sets();
  }
  auto overload_sets() -> SemIR::OverloadSetStore& {
    return sem_ir().overload_sets();
  }
  auto functions() -> SemIR::FunctionStore& { return sem_ir().functions(); }
  auto generated_functions() -> SemIR::GeneratedFunctionStore& {
    return sem_ir().generated_functions();
  }
  auto thunks() -> SemIR::ThunkStore& { return sem_ir().thunks(); }
  auto classes() -> SemIR::ClassStore& { return sem_ir().classes(); }
  auto fields() -> SemIR::FieldStore& { return sem_ir().fields(); }
  auto vtables() -> SemIR::VtableStore& { return sem_ir().vtables(); }
  auto interfaces() -> SemIR::InterfaceStore& { return sem_ir().interfaces(); }
  auto named_constraints() -> SemIR::NamedConstraintStore& {
    return sem_ir().named_constraints();
  }
  auto require_impls() -> SemIR::RequireImplsStore& {
    return sem_ir().require_impls();
  }
  auto require_impls_blocks() -> SemIR::RequireImplsBlockStore& {
    return sem_ir().require_impls_blocks();
  }
  auto observes() -> SemIR::ObserveStore& { return sem_ir().observes(); }
  auto observe_blocks() -> SemIR::ObserveBlockStore& {
    return sem_ir().observe_blocks();
  }
  auto associated_constants() -> SemIR::AssociatedConstantStore& {
    return sem_ir().associated_constants();
  }
  auto declared_facet_types() -> SemIR::DeclaredFacetTypeStore& {
    return sem_ir().declared_facet_types();
  }
  auto impls() -> SemIR::ImplStore& { return sem_ir().impls(); }
  auto specific_interfaces() -> SemIR::SpecificInterfaceStore& {
    return sem_ir().specific_interfaces();
  }
  auto generics() -> SemIR::GenericStore& { return sem_ir().generics(); }
  auto specifics() -> SemIR::SpecificStore& { return sem_ir().specifics(); }
  auto import_irs() -> SemIR::ImportIRStore& { return sem_ir().import_irs(); }
  auto import_ir_insts() -> SemIR::ImportIRInstStore& {
    return sem_ir().import_ir_insts();
  }
  auto import_refs() -> SemIR::ImportRefStore& {
    return sem_ir().import_refs();
  }
  auto ast_context() -> clang::ASTContext& {
    return cpp_context()->ast_context();
  }
  auto clang_sema() -> clang::Sema& { return cpp_context()->sema(); }
  auto clang_decls() -> SemIR::ClangDeclStore& {
    return sem_ir().clang_decls();
  }
  auto clang_decl_signatures() -> SemIR::ClangDeclSignatureStore& {
    return sem_ir().clang_decl_signatures();
  }
  auto names() -> SemIR::NameStoreWrapper { return sem_ir().names(); }
  auto name_scopes() -> SemIR::NameScopeStore& {
    return sem_ir().name_scopes();
  }
  auto struct_type_fields() -> SemIR::StructTypeFieldsStore& {
    return sem_ir().struct_type_fields();
  }
  auto custom_layouts() -> SemIR::CustomLayoutStore& {
    return sem_ir().custom_layouts();
  }
  auto types() -> SemIR::TypeStore& { return sem_ir().types(); }
  // Instructions should be added with `AddInst` or `AddInstInNoBlock` from
  // `inst.h`. This is `const` to prevent accidental misuse.
  auto insts() const -> const SemIR::InstStore& { return sem_ir().insts(); }
  auto constant_values() -> SemIR::ConstantValueStore& {
    return sem_ir().constant_values();
  }
  auto inst_blocks() -> SemIR::InstBlockStore& {
    return sem_ir().inst_blocks();
  }
  auto constants() -> SemIR::ConstantStore& { return sem_ir().constants(); }
  auto expr_regions() -> SemIR::ExprRegionStore& {
    return sem_ir().expr_regions();
  }
  auto bundles() -> SemIR::BundleStore& { return sem_ir().bundles(); }
  auto total_ir_count() const -> int { return total_ir_count_; }
  auto mangle_string_fingerprint() const -> bool {
    return mangle_string_fingerprint_;
  }

  auto clang_function_pointer_types() -> SemIR::ClangFunctionPointerTypeStore& {
    return sem_ir().clang_function_pointer_types();
  }
  auto clang_function_pointer_types() const
      -> const SemIR::ClangFunctionPointerTypeStore& {
    return sem_ir().clang_function_pointer_types();
  }

  // --------------------------------------------------------------------------
  // End of SemIR::File members.
  // --------------------------------------------------------------------------

 private:
  // Handles diagnostics.
  DiagnosticEmitterBase* emitter_;

  // Returns a lazily constructed TreeAndSubtrees.
  Parse::GetTreeAndSubtreesFn tree_and_subtrees_getter_;

  // The SemIR::File being added to.
  SemIR::File* sem_ir_;
  // The total number of files.
  int total_ir_count_;

  // The C++ checking context.
  std::unique_ptr<CppContext> cpp_context_;

  // Whether to print verbose output.
  llvm::raw_ostream* vlog_stream_;

  // The stack during Build. Will contain file-level parse nodes on return.
  NodeStack node_stack_;

  // The stack of instruction blocks being used for general IR generation.
  InstBlockStack inst_block_stack_;

  // The stack of instruction blocks that contain pattern instructions.
  InstBlockStack pattern_block_stack_;

  // The stack of instruction blocks being used for param and arg ref blocks.
  ParamAndArgRefsStack param_and_arg_refs_stack_;

  // The stack of instruction blocks being used for type information while
  // processing arguments. This is used in parallel with
  // param_and_arg_refs_stack_. It's used for:
  // - Struct literals, where we need to track names for a type separate from
  //   the literal arguments.
  // - The associated entries witness table, while parsing an interface.
  InstBlockStack args_type_info_stack_;

  // The stack of StructTypeFields for in-progress StructTypeLiterals,
  // StructLiteral values, and StructPatterns.
  ArrayStack<SemIR::StructTypeField> struct_type_fields_stack_;

  // The stack of FieldDecls for in-progress Class definitions.
  ArrayStack<SemIR::InstId> field_decls_stack_;

  // The stack of `friend` decls for in-progress Class definitions, identified
  // by the constant value of an expression that names them.
  ArrayStack<SemIR::ConstantId> friend_scopes_stack_;

  // The stack of RequireImpls for in-progress Interface and Constraint
  // definitions.
  RequireImplsStack require_impls_stack_;

  // The stack of Observe for in-progress Interface and Function
  // definitions.
  ArrayStack<SemIR::ObserveId> observe_stack_;

  // See `confirmed_observes()`.
  Map<SemIR::ObserveId, ScopeIndex> confirmed_observes_;

  // The stack used for qualified declaration name construction.
  DeclNameStack decl_name_stack_;

  // The stack of declarations that could have modifiers.
  DeclIntroducerStateStack decl_introducer_state_stack_;

  // The stack of scopes we are currently within.
  ScopeStack scope_stack_;

  // The worklist of deferred definition tasks to perform at the end of the
  // enclosing deferred definition scope.
  DeferredDefinitionWorklist deferred_definition_worklist_;

  // The stack of generic regions we are currently within.
  GenericRegionStack generic_region_stack_;

  // Contains a vtable block for each `class` scope which is currently being
  // defined, regardless of whether the class can have virtual functions.
  InstBlockStack vtable_stack_;

  // Instructions which are operands to an `export` directive. This becomes
  // `InstBlockId::Exports`.
  llvm::SmallVector<SemIR::InstId> exports_;

  // Instructions that will be scanned for export as global variables. This
  // becomes `InstBlockId::ExtraGlobalVariables`.
  llvm::SmallVector<SemIR::InstId> extra_global_variables_;

  // Maps CheckIRId to ImportIRId.
  CheckIRToImportIRStore check_ir_map_;

  // Per-import constant values. These refer to the main IR and mainly serve as
  // a lookup table for quick access.
  //
  // Inline 0 elements because it's expected to require heap allocation.
  llvm::SmallVector<SemIR::ConstantValueStore, 0> import_ir_constant_values_;

  // See `per_instantiation_walk_cache()`.
  PerInstantiationWalkCache per_instantiation_walk_cache_;

  // Declaration instructions of entities that should have definitions by the
  // end of the current source file.
  llvm::SmallVector<SemIR::InstId> definitions_required_by_decl_;

  // Entities that should have definitions by the end of the current source
  // file, because of a generic was used a concrete specific. This is currently
  // only tracking specific functions that should have a definition emitted.
  llvm::SmallVector<std::pair<SemIR::LocId, SemIR::SpecificId>>
      definitions_required_by_use_;

  // State for global initialization.
  GlobalInit global_init_;

  // Instructions which are generated as a result of imports; both `ImportRef`s
  // and instructions they generate. For example, when a name reference resolves
  // an imported function, the `ImportRefLoaded` results in a `FunctionDecl`,
  // and both end up here. The `FunctionDecl` shouldn't use the current block on
  // inst_block_stack_ because it's not tied to the referencing scope.
  //
  // This becomes `InstBlockId::Imports`.
  llvm::SmallVector<SemIR::InstId> imports_;

  // Entities which are generated internally to the toolchain, to represent
  // builtin concepts which should be dumped as part of `SemIR`. For example,
  // when doing destruction, the `Destroy.Op` function is generated, and will be
  // found here.
  //
  // This becomes `InstBlockId::Generated`.
  llvm::SmallVector<SemIR::InstId> generated_;

  // Map from an AnyBindingPattern inst to precomputed parts of the
  // pattern-match SemIR for it.
  Map<SemIR::InstId, BindingPatternInfo> bind_name_map_;

  // See `cpp_catching_thunk_decls()`.
  Map<SemIR::FunctionId, SemIR::InstId> cpp_catching_thunk_decls_;

  // See `cpp_upcast_function_decls()`.
  Map<std::pair<SemIR::TypeId, SemIR::TypeId>, SemIR::InstId>
      cpp_upcast_function_decls_;

  // See `cpp_catching_call_results()`.
  Map<SemIR::InstId, SemIR::FunctionId> cpp_catching_call_results_;

  // Each alternative in a Choice gets an entry here, they are stored in
  // declaration order. The vector is consumed and emptied at the end of the
  // Choice definition.
  //
  // TODO: This may need to be a stack of vectors if it becomes possible to
  // define a Choice type inside an alternative's parameter set.
  llvm::SmallVector<ChoiceDeferredBinding> choice_deferred_bindings_;

  // Stack of single-entry regions being built.
  RegionStack region_stack_;

  // The statte of the `match_first` block that we are currently checking.
  std::optional<MatchFirstContext> match_first_context_;

  // The stack of `match` `case` arms whose patterns are currently being
  // checked.
  llvm::SmallVector<MatchCaseContext> match_case_stack_;

  // The stack of `match` statements currently being checked, tracking what
  // their arms cover for exhaustiveness.
  llvm::SmallVector<MatchStatementContext> match_statement_stack_;

  // The stack of pack expansions currently being checked.
  llvm::SmallVector<PackExpansionScope> pack_expansion_stack_;

  // See `pack_binding_arities()`.
  Map<SemIR::InstId, SemIR::InstId> pack_binding_arities_;

  // Tracks all ongoing impl lookups in order to ensure that lookup terminates
  // via the acyclic rule and the termination rule.
  llvm::SmallVector<ImplLookupStackEntry> impl_lookup_stack_;

  // Tracks a mapping from (self, interface) to witness, for queries that had
  // final results.
  ImplLookupCacheMap impl_lookup_cache_;

  // See `impl_witness_entry_filler()`.
  std::optional<ImplWitnessEntryFiller> impl_witness_entry_filler_;

  // While non-zero, symbolic lookups for final impls are prevented in order to
  // prevent cycles. This is incremented while replacing `.Self` in a facet type
  // from an impl lookup query that we are searching for a witness for the
  // query.
  int32_t impl_lookup_no_symbolic_final_lookups_ = 0;

  // Tracks impl lookup queries that lead to concrete witness results, along
  // with those results. Used to verify that the same queries produce the same
  // results at the end of the file. Any difference is diagnosed.
  llvm::SmallVector<PoisonedConcreteImplLookupQuery>
      poisoned_concrete_impl_lookup_queries_;

  // Tracks information about constraints in the current `where` expression
  // being checked so that they can be used by later constraints.
  StableStack<WhereStackEntry, 4> where_stack_;

  // Counts the number of `where` expressions in the type of the binding
  // currently being checked.
  int32_t binding_type_where_count_ = 0;

  // Track impl declarations that are underway. If we're declaring an impl for
  // `C as I`, an impl lookup query for `C as I` or `.Self as I` should find
  // that impl being declared (even though it does not yet exist).
  StableStack<DeclaringImplDecl, 1> declaring_impl_decls_;

  // Tracks if we are currently identifying a facet type, which causes
  // LookupImplWitness instructions to not resolve to final witnesses by
  // redirecting them to form IdentifiedWitness instructions. The caller to
  // identify must replace any IdentifiedWitness instructions in the
  // IdentifiedFacetType before using the values there.
  int32_t eval_impl_lookup_to_identified_witness_ = 0;

  // See `deferred_structural_requires()`.
  llvm::SmallVector<DeferredStructuralRequire> deferred_structural_requires_;

  // See `structural_check_deferrals()`.
  int* structural_check_deferrals_ = nullptr;

  // See `delayed_action_depth()`.
  int delayed_action_depth_ = 0;

  // See `operand_ends()`.
  Map<SemIR::InstId, OperandEnd> operand_ends_;

  // See `call_operands()`.
  CallOperands call_operands_;

  // See `conditional_cleanups()` and `conditional_exprs()`.
  Map<SemIR::InstId, ConditionalCleanup> conditional_cleanups_;
  llvm::SmallVector<ConditionalExpr, 0> conditional_exprs_;

  // See `cleanup_completion_indices()`.
  Map<SemIR::InstId, int32_t> cleanup_completion_indices_;

  // See `delayed_action_cleanups()`.
  DelayedActionCleanups* delayed_action_cleanups_ = nullptr;

  // See `delayed_action_specific()`.
  DelayedActionSpecific delayed_action_specific_;

  // Declared return form for the in-progress function declaration, if any.
  std::optional<FormExpr> return_form_expr_;

  // A stack of impl definitions that have been started but not finished yet.
  llvm::SmallVector<ImplDefinitionStackEntry> impl_definition_stack_;

  // See `CoreIdentifierCache` for details.
  CoreIdentifierCache core_identifiers_;

  bool mangle_string_fingerprint_;

  // Scope for querying member access. For example, when checking a class
  // method, this would be set to the scope of that method's class.
  //
  // This is updated by `DeclNameStack`. During monomorphization, it is updated
  // by `TryEvalBlockForSpecific`.
  SemIR::NameScopeId access_context_ = SemIR::NameScopeId::None;

  // Storage for identified facet types.
  IdentifiedFacetTypeStore identified_facet_types_;
};

inline constexpr Context::FormExpr Context::FormExpr::Error = {
    .form_inst_id = SemIR::ErrorInst::InstId,
    .type_component_inst_id = SemIR::ErrorInst::TypeInstId,
    .type_component_id = SemIR::ErrorInst::TypeId};

inline constexpr Context::FormExpr Context::FormExpr::None = {
    .form_inst_id = SemIR::InstId::None,
    .type_component_inst_id = SemIR::TypeInstId::None,
    .type_component_id = SemIR::TypeId::None};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CONTEXT_H_
