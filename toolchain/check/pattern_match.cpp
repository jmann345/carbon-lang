// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/pattern_match.h"

#include <functional>
#include <optional>
#include <utility>
#include <variant>
#include <vector>

#include "common/map.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringExtras.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/literal.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/return.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst_kind.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/thunk.h"
#include "toolchain/sem_ir/vtable.h"

namespace Carbon::Check {

namespace {

// State for caller-side pattern matching.
struct CallerState {
  // The in-progress contents of the `Call` arguments block.
  llvm::SmallVector<SemIR::InstId> call_args;

  // The C++ declaration of an imported callee, if any.
  const SemIR::ClangDecl* cpp_callee = nullptr;

  // The caller is an override thunk that only adjusts the receiver.
  bool forward_var_args = false;
};

// Manages the allocation of call parameter indices.
class IndexSource {
 public:
  // Creates an IndexSource that will allocate indices starting from
  // `next_index`.
  explicit IndexSource(SemIR::CallParamIndex next_index)
      : next_index_(next_index) {}

  // Returns the index that will be allocated next.
  auto Peek() const -> SemIR::CallParamIndex { return next_index_; }

  // Allocates and returns the next index.
  auto Allocate() -> SemIR::CallParamIndex {
    auto result = next_index_;
    ++next_index_.index;
    return result;
  }

 private:
  SemIR::CallParamIndex next_index_;
};

// State for callee-side pattern matching.
struct CalleeState {
  // Pushes an inst onto the list of `Call` parameter patterns whose constant
  // value is the substituted constant value of `pattern_id` in `specific_id`.
  auto PushCallParamPattern(Context& context, SemIR::LocId loc_id,
                            SemIR::InstId pattern_id,
                            SemIR::SpecificId specific_id) -> void {
    call_param_patterns.push_back(
        WrapInstForSpecific(context, loc_id, pattern_id, specific_id).inst_id);
  }

  IndexSource index;

  // The in-progress contents of the `Call` parameters block.
  llvm::SmallVector<SemIR::InstId> call_params;

  // The in-progress contents of the `Call` parameter patterns block.
  llvm::SmallVector<SemIR::InstId> call_param_patterns;
};

// State for local pattern matching.
struct LocalState {
  // True when this walk is the match-bind pass of a `match` `case` arm
  // (`MatchCaseBindPatternMatch`): subtrees without bindings prune — the
  // test pass owns expression-pattern regions, and splicing a region twice
  // is not supported (see `InsertHere`) — the tuple and struct pre-work
  // walk the scrutinee's own tuple or struct type instead of converting to
  // the pattern's (see `DoMatchCaseTuplePreWork` and
  // `DoMatchCaseStructPreWork`), and `VarStorage` for `var` patterns is
  // emitted on demand instead of read from the full-pattern frame, which
  // the arm pops before the bind pass runs (see `DoVarPreWorkImpl`). `let`
  // and `var` behavior is unchanged when this is false.
  bool in_match_case_bind = false;
  // Whether the pattern match is the initializer of a global `let` or `var`.
  bool in_global_init;
};

// State for thunk pattern matching.
struct ThunkState {
  // The not-yet-processed `Call` arguments for the outer call.
  llvm::ArrayRef<SemIR::InstId> outer_call_args;
};

// State for `match` `case` pattern matching: the refutable test pass, which
// emits the arm's boolean condition into the current (test) block. It prunes
// at irrefutable subtrees: bindings are irrefutable and belong to the bind
// pass, which owns their `bind_name_map` entries. Each refutable leaf
// appends its condition to the flat results array the caller pushed; the
// caller folds them into the arm's single condition. See
// `MatchCasePatternMatch`.
struct MatchCaseState {
  // The `MatchCase` parse node for an unguarded arm, or the
  // `MatchCaseGuardIntroducer` node for a guarded arm, used as the
  // location of the emitted comparison insts.
  Parse::NodeId case_node_id;

  // The root pattern inst this walk was entered with. An error-typed
  // expression leaf BELOW the root recovers — it contributes an errored
  // condition and checking continues — but the root itself keeps the legacy
  // constant-integer TODO, which aborts checking (pinned by
  // operators/fail_question.carbon's `case H(0)?`).
  SemIR::InstId root_pattern_id;
};

using State = std::variant<CallerState*, CalleeState*, LocalState*, ThunkState*,
                           MatchCaseState*>;

// The worklist and state machine for a pattern-matching operation.
//
// Conceptually, pattern matching is a recursive traversal of the pattern inst
// tree: we match a pattern inst to a scrutinee inst by converting the scrutinee
// as needed, matching any subpatterns against corresponding parts of the
// scrutinee, and assembling the results of those sub-matches to form the result
// of the whole match.
//
// This recursive traversal is implemented as a stack of work items, each
// associated with a particular pattern inst. There are two types of work items,
// PreWork and PostWork, which correspond to the work that is done before and
// after visiting an inst's subpatterns, and are handled by DoPreWork and
// DoPostWork overloads, respectively. Note that when there are no subpatterns,
// DoPreWork may push a PostWork onto the stack, or may do the post-work (if
// any) locally.
//
// DoPostWork is primarily responsible for computing the pattern's result and
// adding it to result_stack_. However, the result of matching a pattern is
// often not needed, so to avoid emitting unnecessary SemIR, it should only do
// that if need_subpattern_results() is true.
//
// The traversal behavior depends on the kind of matching being performed. In
// particular, many parts of a function signature pattern are irrelevant to the
// caller, or to the callee, in which case no work will be done in that part of
// the traversal. If an entire subpattern is known to be irrelevant in the
// current matching context, it will not be traversed at all.
class MatchContext {
 public:
  struct PreWork : Printable<PreWork> {
    // `None` when processing the callee side, or when processing the caller
    // side and no value was supplied, in expectation of using a default value
    // from the corresponding callee pattern.
    SemIR::InstId scrutinee_id;

    auto Print(llvm::raw_ostream& out) const -> void {
      out << "{PreWork, scrutinee_id: " << scrutinee_id << "}";
    }
  };

  struct PostWork : Printable<PostWork> {
    auto Print(llvm::raw_ostream& out) const -> void { out << "{PostWork}"; }
  };

  struct WorkItem : Printable<WorkItem> {
    SemIR::InstId pattern_id;

    std::variant<PreWork, PostWork> work;

    // If true, disables diagnostics that would otherwise require scrutinee_id
    // to be tagged with `ref`. Only affects caller pattern matching.
    bool allow_unmarked_ref = false;

    auto Print(llvm::raw_ostream& out) const -> void {
      out << "{pattern_id: " << pattern_id << ", work: ";
      std::visit([&](const auto& work) { out << work; }, work);
      out << ", allow_unmarked_ref: " << allow_unmarked_ref << "}";
    }
  };

  // Constructs a MatchContext that uses the substituted constant values of
  // patterns in the given specific.
  explicit MatchContext(Context& context, SemIR::LocId loc_id,
                        SemIR::SpecificId specific_id = SemIR::SpecificId::None)
      : specific_id_stack_({specific_id}), context_(context), loc_id_(loc_id) {}

  // Performs pattern matching for the given work item.
  auto Match(State state, WorkItem entry) -> void;

  // Performs pattern matching for the given work item, and returns the result.
  auto MatchWithResult(State state, WorkItem entry) -> SemIR::InstId;

  // Performs pattern matching for the given work item, and returns the flat
  // list of collected results — the `match` `case` test pass collects one
  // condition per refutable leaf, in element order, for the caller to fold.
  auto MatchWithConditions(State state, WorkItem entry)
      -> llvm::SmallVector<SemIR::InstId>;

 private:
  // Whether the result of the work item at the top of the stack is needed.
  auto need_subpattern_results() const -> bool {
    return !results_stack_.empty();
  }

  // Adds `entry` to the front of the worklist.
  auto AddWork(WorkItem entry) -> void { stack_.push_back(entry); }

  // Adds the elements of the pattern `entry`, whose scrutinee is not known
  // because of an error that was diagnosed. In a declaration they are still
  // visited, so that each `var` pattern among them takes its storage.
  auto AddWorkAfterError(State state,
                         llvm::ArrayRef<SemIR::InstId> subpattern_ids,
                         WorkItem entry) -> void {
    if (!std::holds_alternative<LocalState*>(state)) {
      return;
    }
    for (auto subpattern_id : llvm::reverse(subpattern_ids)) {
      AddWork({.pattern_id = subpattern_id,
               .work = PreWork{.scrutinee_id = SemIR::ErrorInst::InstId},
               .allow_unmarked_ref = entry.allow_unmarked_ref});
    }
  }

  // Sets `entry.work` to `PostWork` and adds it to the front of the worklist.
  auto AddAsPostWork(WorkItem entry) -> void {
    entry.work = PostWork{};
    AddWork(entry);
  }

  // Dispatches `entry` to the appropriate DoWork method based on the kinds of
  // `entry.pattern_id` and `entry.work`.
  auto Dispatch(State state, WorkItem entry) -> void;

  // Do the pre-work for `entry`. `entry.work` must be a `PreWork` containing
  // `scrutinee_id`, and the pattern argument must be the value of
  // `entry.pattern_id` in `context`.
  auto DoPreWork(State state, SemIR::AnyBindingPattern binding_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::AnyParamPattern param_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::AnyReturnPattern return_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::ExprPattern expr_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::FieldDecl field_decl,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::ReturnSlotPattern return_slot_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::VarPattern var_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::TuplePattern tuple_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::StructPattern struct_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::SpliceInst splice,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::SpecificConstant specific_constant,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::ImportRefLoaded import_ref,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::DefaultValuePattern default_value_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;
  auto DoPreWork(State state, SemIR::PackExpansionPattern pack_pattern,
                 SemIR::InstId scrutinee_id, WorkItem entry) -> void;

  // Do the post-work for `entry`. `entry.work` must be a `PostWork`, and
  // the pattern argument must be the value of `entry.pattern_id` in `context_`.
  auto DoPostWork(State state, SemIR::AnyBindingPattern binding_pattern,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::VarPattern var_pattern, WorkItem entry)
      -> void;
  auto DoPostWork(State state, SemIR::AnyParamPattern param_pattern,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::ExprPattern expr_pattern, WorkItem entry)
      -> void;
  auto DoPostWork(State state, SemIR::ReturnSlotPattern return_slot_pattern,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::TuplePattern tuple_pattern,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::StructPattern struct_pattern,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::SpecificConstant specific_constant,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::ImportRefLoaded import_ref,
                  WorkItem entry) -> void;
  auto DoPostWork(State state, SemIR::DefaultValuePattern default_value_pattern,
                  WorkItem entry) -> void;

  // Performs the core logic of matching a variable pattern whose expected
  // scrutinee type is `expected_type_id`, but returns the scrutinee that its
  // subpattern should be matched with, rather than pushing it onto the
  // worklist. This is factored out so it can be reused by `VarParamPattern`,
  // which needs to do the pre-work of both a `VarPattern` and a
  // `RefParamPattern`.
  auto DoVarPreWorkImpl(State state, SemIR::TypeId expected_type_id,
                        SemIR::InstId scrutinee_id, WorkItem entry) const
      -> SemIR::InstId;

  // Performs the core logic of matching `entry.scrutinee_id` against the
  // constant value of `entry.pattern_id`, rather than against the pattern inst
  // itself. Factored out so that it can be reused across all inst kinds that
  // can indirectly represent patterns, like `ImportRefLoaded` and
  // `SpecificConstant`.
  auto DoIndirectPreWorkImpl(State state, WorkItem entry) -> void;

  // The tuple pre-work for both passes of a `match` `case` arm. Unlike the
  // shared tuple pre-work, this walks the SCRUTINEE's own tuple type: the
  // pattern's tuple type carries expression-element types such as
  // `Core.IntLiteral` (pattern.cpp), so a design-valid `case (1, b: i32)`
  // has no conversion from a real `(i32, i32)` scrutinee — the whole-tuple
  // conversion is skipped, the arity is checked against the scrutinee's
  // `TupleType`, element accesses take the scrutinee's element types, and
  // per-leaf typing is left to the leaves (the `==` at expression leaves,
  // the per-binding conversion in the bind pass). Subtrees the pass prunes —
  // irrefutable ones in the test pass, binding-free ones in the bind pass —
  // get no element access at all.
  auto DoMatchCaseTuplePreWork(SemIR::TuplePattern tuple_pattern,
                               SemIR::InstId scrutinee_id, WorkItem entry,
                               bool is_test_pass) -> void;

  // The struct pre-work for both passes of a `match` `case` arm, the
  // `DoMatchCaseTuplePreWork` twin with a name-keyed field walk: the
  // whole-aggregate conversion path is structurally unusable here, because
  // a field-subset pattern's own struct type has FEWER fields than the
  // scrutinee's and `ConvertStructToStructOrClass` diagnoses any source
  // field absent from the destination — the opposite of the design's
  // discard rule. So both passes walk the SCRUTINEE's own struct type:
  // pattern field names (from the pattern's type) resolve against the
  // scrutinee's field table name-keyed and order-free (each field-pattern
  // matches "the same-named element", docs/design/pattern_matching.md,
  // "Struct patterns"), unknown and unmentioned-without-`_` fields
  // diagnose, and each non-pruned field gets an eager `StructAccess` with
  // the scrutinee field's type and index, with sub-matches emitted in
  // pattern (lexical) order. Subtrees the pass prunes — irrefutable ones in
  // the test pass, binding-free ones in the bind pass — get no field
  // access at all.
  auto DoMatchCaseStructPreWork(SemIR::StructPattern struct_pattern,
                                SemIR::InstId scrutinee_id, WorkItem entry,
                                bool is_test_pass) -> void;

  // Emits the refutable test for an expression pattern in a `match` `case`
  // and returns the boolean condition inst, `ErrorInst::InstId` for an
  // already-diagnosed error-typed leaf below the root, or `None` after
  // diagnosing an unsupported case-pattern shape with a "semantics TODO"
  // diagnostic (which aborts checking). `pattern_id` is the `ExprPattern`
  // inst being matched, compared against the walk's root to scope the
  // error-leaf recovery.
  auto DoMatchCaseExprPattern(const MatchCaseState& match_case_state,
                              SemIR::ExprPattern expr_pattern,
                              SemIR::InstId pattern_id,
                              SemIR::InstId scrutinee_id) -> SemIR::InstId;

  // Asserts that there is a single inst in the top array in `results_stack_`,
  // pops that array, and returns the inst.
  auto PopResult() -> SemIR::InstId {
    CARBON_CHECK(results_stack_.PeekArray().size() == 1);
    auto value_id = results_stack_.PeekArray()[0];
    results_stack_.PopArray();
    return value_id;
  }

  // The stack of work to be processed.
  llvm::SmallVector<WorkItem> stack_;

  // The stack of in-progress match results. Each array in the stack represents
  // a single result, which may have multiple sub-results.
  ArrayStack<SemIR::InstId> results_stack_;

  // The top of this stack represents the specific that should currently be
  // substituted into pattern insts before matching them (if any). This is
  // never empty, because the constructor pushes an initial specific that
  // should never be popped.
  llvm::SmallVector<SemIR::SpecificId> specific_id_stack_;

  Context& context_;
  SemIR::LocId loc_id_;
};

}  // namespace

// TODO: There is a cycle through pattern matching with an action.
// NOLINTNEXTLINE(misc-no-recursion)
auto MatchContext::Match(State state, WorkItem entry) -> void {
  Diagnostics::ContextScope diagnostic_context(
      &context_.emitter(), [&](auto& builder) {
        if (std::holds_alternative<CallerState*>(state)) {
          CARBON_DIAGNOSTIC_LABEL(InCallToFunctionParam,
                                  "initializing function parameter");
          builder.Attach(entry.pattern_id, InCallToFunctionParam);
        }
      });
  CARBON_CHECK(stack_.empty());
  stack_.push_back(entry);
  while (!stack_.empty()) {
    Dispatch(state, stack_.pop_back_val());
  }
}

// TODO: There is a cycle through pattern matching with an action.
// NOLINTNEXTLINE(misc-no-recursion)
auto MatchContext::MatchWithResult(State state, WorkItem entry)
    -> SemIR::InstId {
  results_stack_.PushArray();
  Match(state, entry);
  return PopResult();
}

auto MatchContext::MatchWithConditions(State state, WorkItem entry)
    -> llvm::SmallVector<SemIR::InstId> {
  results_stack_.PushArray();
  Match(state, entry);
  llvm::SmallVector<SemIR::InstId> conditions(
      results_stack_.PeekArray().begin(), results_stack_.PeekArray().end());
  results_stack_.PopArray();
  return conditions;
}

// Inserts the given region into the current code block. If the region
// consists of a single block, this will be implemented as a `splice_block`
// inst. Otherwise, this will end the current block with a branch to the entry
// block of the region, and add future insts to a new block which is the
// immediate successor of the region's exit block. As a result, this cannot be
// called more than once for the same region.
static auto InsertHere(Context& context, SemIR::ExprRegionId region_id)
    -> SemIR::InstId {
  auto region = context.expr_regions().Get(region_id);
  auto exit_block = context.inst_blocks().Get(region.block_ids.back());
  if (region.block_ids.size() == 1) {
    // TODO: Is it possible to avoid leaving an "orphan" block in the IR in the
    // first two cases?
    if (exit_block.empty()) {
      return region.result_id;
    }
    if (exit_block.size() == 1) {
      context.inst_block_stack().AddInstId(exit_block.front());
      return region.result_id;
    }
    return AddInst<SemIR::SpliceBlock>(
        context, SemIR::LocId(region.result_id),
        {.type_id = context.insts().Get(region.result_id).type_id(),
         .block_id = region.block_ids.front(),
         .result_id = region.result_id});
  }
  if (context.region_stack().empty()) {
    context.TODO(region.result_id,
                 "Control flow expressions are currently only supported inside "
                 "functions.");
    return SemIR::ErrorInst::InstId;
  }
  AddInst(context, SemIR::LocIdAndInst::NoLoc<SemIR::Branch>(
                       {.target_id = region.block_ids.front()}));
  context.inst_block_stack().Pop();
  // TODO: this will cumulatively cost O(MN) running time for M blocks
  // at the Nth level of the stack. Figure out how to do better.
  context.region_stack().AddToRegion(region.block_ids);
  auto resume_with_block_id =
      context.insts().GetAs<SemIR::Branch>(exit_block.back()).target_id;
  CARBON_CHECK(context.inst_blocks().GetOrEmpty(resume_with_block_id).empty());
  context.inst_block_stack().Push(resume_with_block_id);
  context.region_stack().AddToRegion(resume_with_block_id,
                                     SemIR::LocId(region.result_id));
  return region.result_id;
}

// The shared representation walk behind the choice-scrutinee queries below:
// if `type_id` is a complete choice class type — entity truth via
// `Class::is_choice` — whose object representation has the choice storage
// layout (a `StructType` whose field 0 is `.discriminant`;
// docs/design/unions.md, "Relationship to choice types"), returns the
// discriminant field's type, whatever that type is; returns nullopt otherwise,
// including for the error-recovery repr of a choice all of whose payloads were
// rejected (its object repr is the error type, not a `StructType`).
static auto GetChoiceDiscriminantFieldType(Context& context,
                                           SemIR::TypeId type_id)
    -> std::optional<SemIR::TypeId> {
  auto unqualified_type_id = context.types().GetUnqualifiedType(type_id);
  auto class_type =
      context.types().TryGetAsIfValid<SemIR::ClassType>(unqualified_type_id);
  if (!class_type) {
    return std::nullopt;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  if (!class_info.is_choice || !class_info.is_complete()) {
    return std::nullopt;
  }
  auto object_repr_id =
      class_info.GetObjectRepr(context.sem_ir(), class_type->specific_id);
  auto struct_type =
      context.types().TryGetAsIfValid<SemIR::StructType>(object_repr_id);
  if (!struct_type) {
    return std::nullopt;
  }
  auto fields = context.struct_type_fields().Get(struct_type->fields_id);
  if (fields.empty() ||
      fields.front().name_id != SemIR::NameId::ChoiceDiscriminant) {
    return std::nullopt;
  }
  return context.types().GetTypeIdForTypeInstId(fields.front().type_inst_id);
}

auto GetChoiceDiscriminantType(Context& context, SemIR::TypeId type_id)
    -> std::optional<SemIR::TypeId> {
  auto disc_type_id = GetChoiceDiscriminantFieldType(context, type_id);
  if (!disc_type_id || !context.types().TryGetIntTypeInfo(*disc_type_id)) {
    return std::nullopt;
  }
  return disc_type_id;
}

auto IsMatchableChoiceType(Context& context, SemIR::TypeId type_id) -> bool {
  auto disc_type_id = GetChoiceDiscriminantFieldType(context, type_id);
  if (!disc_type_id) {
    return false;
  }
  // Two or more alternatives dispatch on an integer discriminant; fewer than
  // two have the empty-tuple discriminant field (handle_choice.cpp) — nothing
  // to test at dispatch, but a matchable scrutinee. Any other field type is not
  // a shape `handle_choice.cpp` produces; fail safe.
  return context.types().TryGetIntTypeInfo(*disc_type_id).has_value() ||
         *disc_type_id == GetTupleType(context, {});
}

auto LookupChoiceAlternative(Context& context, SemIR::TypeId type_id,
                             SemIR::NameId name_id)
    -> std::optional<SemIR::ChoiceAlternative> {
  auto unqualified_type_id = context.types().GetUnqualifiedType(type_id);
  auto class_type =
      context.types().TryGetAsIfValid<SemIR::ClassType>(unqualified_type_id);
  if (!class_type) {
    return std::nullopt;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  for (const auto& alternative : class_info.choice_alternatives) {
    if (alternative.name_id == name_id) {
      return alternative;
    }
  }
  return std::nullopt;
}

auto GetChoicePayloadInfo(Context& context, SemIR::TypeId type_id,
                          int32_t payload_field_index)
    -> std::optional<ChoicePayloadInfo> {
  auto unqualified_type_id = context.types().GetUnqualifiedType(type_id);
  auto class_type =
      context.types().TryGetAsIfValid<SemIR::ClassType>(unqualified_type_id);
  if (!class_type) {
    return std::nullopt;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  if (!class_info.is_choice || !class_info.is_complete()) {
    return std::nullopt;
  }
  auto object_repr_id =
      class_info.GetObjectRepr(context.sem_ir(), class_type->specific_id);
  return GetChoicePayloadInfoForRepr(context, object_repr_id,
                                     payload_field_index);
}

auto GetChoicePayloadInfoForRepr(Context& context, SemIR::TypeId object_repr_id,
                                 int32_t payload_field_index)
    -> std::optional<ChoicePayloadInfo> {
  auto struct_type =
      context.types().TryGetAsIfValid<SemIR::StructType>(object_repr_id);
  if (!struct_type) {
    return std::nullopt;
  }
  auto fields = context.struct_type_fields().Get(struct_type->fields_id);
  if (fields.size() < 2 || fields[1].name_id != SemIR::NameId::ChoicePayload) {
    return std::nullopt;
  }
  auto payload_region_type_id =
      context.types().GetTypeIdForTypeInstId(fields[1].type_inst_id);
  auto custom_layout = context.types().TryGetAsIfValid<SemIR::CustomLayoutType>(
      payload_region_type_id);
  if (!custom_layout) {
    return std::nullopt;
  }
  auto payload_fields =
      context.struct_type_fields().Get(custom_layout->fields_id);
  if (payload_field_index < 0 ||
      payload_field_index >= static_cast<int32_t>(payload_fields.size())) {
    return std::nullopt;
  }
  return ChoicePayloadInfo{
      .payload_region_type_id = payload_region_type_id,
      .payload_tuple_type_id = context.types().GetTypeIdForTypeInstId(
          payload_fields[payload_field_index].type_inst_id)};
}

auto EmitChoiceDiscriminantTest(Context& context, SemIR::LocId loc_id,
                                SemIR::InstId scrutinee_id,
                                SemIR::TypeId disc_type_id,
                                int32_t alternative_index) -> SemIR::InstId {
  auto index_value_id = ConvertToValueOfType(
      context, loc_id,
      MakeIntLiteral(context, loc_id, context.ints().Add(alternative_index)),
      disc_type_id);

  auto disc_access_id =
      AddInst<SemIR::ClassElementAccess>(context, loc_id,
                                         {.type_id = disc_type_id,
                                          .base_id = scrutinee_id,
                                          .index = SemIR::ElementIndex(0)});
  SemIR::InstId args[] = {context.types().GetTypeInstId(disc_type_id)};
  auto eq_id = BuildBinaryOperator(context, loc_id,
                                   {.interface_name = CoreIdentifier::EqWith,
                                    .interface_args_ref = args,
                                    .op_name = CoreIdentifier::Equal},
                                   index_value_id, disc_access_id);
  return ConvertToBoolValue(context, loc_id, eq_id);
}

auto MatchCaseAlternativePatternMatch(Context& context,
                                      SemIR::InstId scrutinee_id,
                                      Parse::NodeId case_node_id)
    -> SemIR::InstId {
  CARBON_CHECK(context.match_case_stack().back().alternative,
               "Alternative pattern arm without resolved alternative");
  // Copy: the payload walk below checks pattern code, which could grow the
  // case-arm stack and invalidate a reference.
  auto alternative = *context.match_case_stack().back().alternative;
  auto scrutinee_type_id = context.insts().Get(scrutinee_id).type_id();
  auto disc_type_id = GetChoiceDiscriminantType(context, scrutinee_type_id);

  // An all-binding payload contributes no test of its own; a payload with
  // expression subpatterns must additionally compare the payload's values.
  bool payload_is_refutable = alternative.payload_pattern_id.has_value() &&
                              !alternative.payload_is_irrefutable;

  if (!disc_type_id) {
    // A single-alternative choice: its discriminant is the empty tuple
    // (handle_choice.cpp), so there is nothing to test and any payload
    // conditions are the arm's whole condition — the one alternative is always
    // active, so its payload region reads are total without a dominating
    // discriminant test. The binding extraction in the arm's bind pass
    // (`EmitCaseArmTestAndBind`, handle_match.cpp) stays real. The scrutinee
    // gate admits only choice shapes here.
    CARBON_CHECK(IsMatchableChoiceType(context, scrutinee_type_id),
                 "Alternative pattern with non-choice scrutinee");
    if (!payload_is_refutable) {
      return MakeBoolLiteral(context, SemIR::LocId(case_node_id),
                             SemIR::BoolValue::True);
    }
    auto field_ref_id = EmitChoicePayloadFieldAccess(
        context, SemIR::LocId(case_node_id), scrutinee_id,
        alternative.payload_field_index);
    return MatchCasePatternMatch(context, alternative.payload_pattern_id,
                                 field_ref_id, case_node_id);
  }

  auto disc_cond_id = EmitChoiceDiscriminantTest(
      context, case_node_id, scrutinee_id, *disc_type_id, alternative.index);
  if (!payload_is_refutable) {
    return disc_cond_id;
  }

  // The payload's conditions are emitted in a payload block switched to
  // explicitly BEFORE the engine runs on the payload tree, so every
  // payload-region read and compare is strictly dominated by the
  // discriminant test: the payload region of a non-active alternative is
  // uninitialized storage, and a hoisted load would feed poison to a branch
  // (the dominance is correctness, not style). The discriminant's failure edge
  // carries `false` to the merge block, so the arm's condition stays a single
  // bool.
  CARBON_CHECK(alternative.payload_field_index >= 0,
               "Refutable payload without payload field");
  auto false_id = MakeBoolLiteral(context, SemIR::LocId(case_node_id),
                                  SemIR::BoolValue::False);
  auto payload_block_id =
      AddDominatedBlockAndBranchIf(context, case_node_id, disc_cond_id);
  auto end_block_id =
      AddDominatedBlockAndBranchWithArg(context, case_node_id, false_id);
  context.inst_block_stack().Pop();
  context.inst_block_stack().Push(end_block_id);
  context.inst_block_stack().Push(payload_block_id);
  context.region_stack().AddToRegion(payload_block_id, case_node_id);

  auto field_ref_id = EmitChoicePayloadFieldAccess(
      context, SemIR::LocId(case_node_id), scrutinee_id,
      alternative.payload_field_index);
  auto payload_cond_id = MatchCasePatternMatch(
      context, alternative.payload_pattern_id, field_ref_id, case_node_id);
  if (!payload_cond_id.has_value()) {
    // An unsupported payload shape was diagnosed with a TODO; checking
    // aborts, so the half-built block structure is abandoned with it.
    return SemIR::InstId::None;
  }
  AddInst<SemIR::BranchWithArg>(
      context, case_node_id,
      {.target_id = end_block_id, .arg_id = payload_cond_id});
  context.inst_block_stack().Pop();
  context.region_stack().AddToRegion(end_block_id, case_node_id);
  auto result_id = AddInst<SemIR::BlockArg>(
      context, case_node_id,
      {.type_id = context.insts().Get(false_id).type_id(),
       .block_id = end_block_id});
  SetBlockArgResultBeforeConstantUse(context, result_id, disc_cond_id,
                                     payload_cond_id, false_id);
  if (payload_cond_id == SemIR::ErrorInst::InstId) {
    // An errored payload element (for example a NameNotFound subpattern).
    // The merge above keeps the CFG well-formed — the errored value flows
    // through the branch arg, the shape the short-circuit operators use —
    // but the arm's condition must surface the error, not the merge's
    // non-error `BlockArg`, so the arm's coverage recording
    // (`EmitCaseArmTestAndBind`, handle_match.cpp) notes the error arm and
    // the exhaustiveness analysis treats coverage as unknowable.
    return SemIR::ErrorInst::InstId;
  }
  return result_id;
}

auto SpliceMatchCaseGuard(Context& context, SemIR::ExprRegionId region_id)
    -> SemIR::InstId {
  return InsertHere(context, region_id);
}

auto IsIrrefutableMatchCasePattern(Context& context, SemIR::InstId pattern_id)
    -> bool {
  // Iterative worklist (misc-no-recursion). Binding patterns — value and
  // `ref` alike — are the irrefutable leaves; tuples, struct patterns, and
  // `var` wrappers recurse (a struct pattern's trailing `_` constrains
  // nothing, and its field-set shape checks error the arm rather than
  // failing at runtime); anything else — expression leaves in particular,
  // and error recovery — is refutable.
  llvm::SmallVector<SemIR::InstId> worklist = {pattern_id};
  while (!worklist.empty()) {
    auto inst_id = worklist.pop_back_val();
    if (auto tuple_pattern =
            context.insts().TryGetAs<SemIR::TuplePattern>(inst_id)) {
      llvm::append_range(worklist,
                         context.inst_blocks().Get(tuple_pattern->elements_id));
      continue;
    }
    if (auto struct_pattern =
            context.insts().TryGetAs<SemIR::StructPattern>(inst_id)) {
      llvm::append_range(
          worklist, context.inst_blocks().Get(struct_pattern->elements_id));
      continue;
    }
    if (auto var_pattern =
            context.insts().TryGetAs<SemIR::VarPattern>(inst_id)) {
      worklist.push_back(var_pattern->subpattern_id);
      continue;
    }
    if (!context.insts().Is<SemIR::ValueBindingPattern>(inst_id) &&
        !context.insts().Is<SemIR::RefBindingPattern>(inst_id)) {
      return false;
    }
  }
  return true;
}

auto TryGetCaseBoolConstant(Context& context, SemIR::InstId pattern_id)
    -> std::optional<SemIR::BoolValue> {
  auto expr_pattern = context.insts().TryGetAs<SemIR::ExprPattern>(pattern_id);
  if (!expr_pattern) {
    return std::nullopt;
  }
  // The region result's memoized constant value — a read, never a
  // re-evaluation — the same hook the usefulness key builder and the test
  // pass (`DoMatchCaseExprPattern`) read.
  auto result_id =
      context.expr_regions().Get(expr_pattern->expr_region_id).result_id;
  auto pattern_const_id = context.constant_values().Get(result_id);
  if (!pattern_const_id.is_concrete()) {
    return std::nullopt;
  }
  auto bool_literal = context.insts().TryGetAs<SemIR::BoolLiteral>(
      context.constant_values().GetInstId(pattern_const_id));
  if (!bool_literal) {
    return std::nullopt;
  }
  return bool_literal->value;
}

auto MarkCoverageMaybeInvalidated(Context::MatchStatementContext& match)
    -> void {
  if (match.scrutinee_is_value) {
    match.may_invalidate_coverage_erroneously = true;
  } else {
    match.may_invalidate_coverage = true;
  }
}

auto BuildMatchCaseUsefulnessKey(
    Context& context, SemIR::InstId pattern_id,
    const std::optional<Context::MatchCaseContext::Alternative>& alternative,
    SemIR::TypeId scrutinee_type_id, Context::MatchStatementContext& match)
    -> std::optional<Context::MatchStatementContext::UsefulnessKey> {
  using Node = Context::MatchStatementContext::UsefulnessKeyNode;
  Context::MatchStatementContext::UsefulnessKey key;
  // A pattern position still to key: the pattern inst — `None` for a
  // synthetic fill position, a scrutinee struct field the pattern omits,
  // which keys `Wildcard` (the design's discard rule) — and the position's
  // scrutinee type, threaded down so struct positions can normalize to the
  // SCRUTINEE's field set (never the pattern's own subset type) and tuple
  // positions can hand their elements' scrutinee types on. An alternative's
  // payload slot takes the alternative's payload element type, since a
  // payload element can be a tuple or a struct (`IsInSliceChoicePayloadType`);
  // the typed cases treat a missing type as a defensive nullopt.
  struct KeyPosition {
    SemIR::InstId inst_id;
    SemIR::TypeId scrutinee_type_id;
  };
  // Pattern positions still to key. Iterative worklist (misc-no-recursion);
  // children are pushed in reverse so the key comes out in preorder,
  // matching the scrutinee's element order.
  llvm::SmallVector<KeyPosition> worklist;

  // An alternative pattern's root is keyed from the resolved alternative
  // rather than the pattern insts: they alone do not carry the discriminant
  // index, and a bare `.Name` root's region constant is a choice value, not
  // an `IntValue`. The design treats a constant choice value as an
  // alternative pattern (docs/design/pattern_matching.md, "Refutability,
  // overlap, usefulness, and exhaustiveness"), so both spellings key
  // through the same node. For a parenthesized `.Name(...)`, the payload
  // `TuplePattern` is the alternative's slot list, not a `Tuple` position
  // of its own; the bare spelling has zero slots.
  if (alternative) {
    int32_t domain = 0;
    if (auto class_type = context.types().TryGetAsIfValid<SemIR::ClassType>(
            context.types().GetUnqualifiedType(scrutinee_type_id))) {
      domain = context.classes()
                   .Get(class_type->class_id)
                   .choice_alternatives.size();
    }
    if (alternative->payload_pattern_id.has_value()) {
      if (alternative->payload_pattern_id != pattern_id) {
        // Defensive: the resolved alternative does not describe this
        // pattern root, so nothing sound can be keyed.
        return std::nullopt;
      }
      auto element_ids = context.inst_blocks().Get(
          context.insts().GetAs<SemIR::TuplePattern>(pattern_id).elements_id);
      // Each slot's scrutinee type is the alternative's payload element type
      // in the scrutinee's specific, so that a struct pattern in a slot
      // normalizes to the payload's field set, whatever its own order.
      auto payload_info = GetChoicePayloadInfo(
          context, scrutinee_type_id, alternative->payload_field_index);
      if (!payload_info) {
        return std::nullopt;
      }
      auto payload_type_inst_ids = context.inst_blocks().Get(
          context.types()
              .GetAs<SemIR::TupleType>(payload_info->payload_tuple_type_id)
              .type_elements_id);
      if (payload_type_inst_ids.size() != element_ids.size()) {
        return std::nullopt;
      }
      key.push_back({.kind = Node::Kind::Alternative,
                     .index = alternative->index,
                     .arity = static_cast<int32_t>(element_ids.size()),
                     .domain = domain});
      for (auto [element_id, type_inst_id] :
           llvm::reverse(llvm::zip_equal(element_ids, payload_type_inst_ids))) {
        worklist.push_back(
            {.inst_id = element_id,
             .scrutinee_type_id =
                 context.types().GetTypeIdForTypeInstId(type_inst_id)});
      }
    } else {
      key.push_back({.kind = Node::Kind::Alternative,
                     .index = alternative->index,
                     .domain = domain});
    }
  } else {
    worklist.push_back(
        {.inst_id = pattern_id, .scrutinee_type_id = scrutinee_type_id});
  }

  while (!worklist.empty()) {
    auto position = worklist.pop_back_val();
    auto inst_id = position.inst_id;
    // A synthetic fill position: the pattern omits this scrutinee struct
    // field, leaving it unconstrained (the design's discard rule), so it
    // keys `Wildcard`. Must precede every read of `inst_id`.
    if (!inst_id.has_value()) {
      key.push_back({.kind = Node::Kind::Wildcard});
      continue;
    }
    // An irrefutable subtree covers its whole position, whatever its
    // internal structure — `IsIrrefutableMatchCasePattern` is the exact
    // predicate — so an all-binding tuple, or an all-binding struct pattern
    // (full-set or subset+`_`), keys as one `Wildcard`, the same as a
    // binding root. This check stays FIRST, before the `Struct` case below
    // is considered.
    if (IsIrrefutableMatchCasePattern(context, inst_id)) {
      key.push_back({.kind = Node::Kind::Wildcard});
      continue;
    }
    if (auto tuple_pattern =
            context.insts().TryGetAs<SemIR::TuplePattern>(inst_id)) {
      // The elements' scrutinee types come from the position's scrutinee
      // `TupleType`; a missing or mismatched type is a defensive nullopt
      // (record-nothing, diagnose-nothing) — a shape-valid arm, the only
      // kind that reaches key building, always matches.
      if (!position.scrutinee_type_id.has_value()) {
        return std::nullopt;
      }
      auto tuple_type = context.types().TryGetAsIfValid<SemIR::TupleType>(
          context.types().GetUnqualifiedType(position.scrutinee_type_id));
      if (!tuple_type) {
        return std::nullopt;
      }
      auto element_ids = context.inst_blocks().Get(tuple_pattern->elements_id);
      auto element_type_inst_ids =
          context.inst_blocks().Get(tuple_type->type_elements_id);
      if (element_ids.size() != element_type_inst_ids.size()) {
        return std::nullopt;
      }
      key.push_back({.kind = Node::Kind::Tuple,
                     .arity = static_cast<int32_t>(element_ids.size())});
      for (auto [element_id, type_inst_id] :
           llvm::reverse(llvm::zip_equal(element_ids, element_type_inst_ids))) {
        worklist.push_back(
            {.inst_id = element_id,
             .scrutinee_type_id =
                 context.types().GetTypeIdForTypeInstId(type_inst_id)});
      }
      continue;
    }
    if (auto struct_pattern =
            context.insts().TryGetAs<SemIR::StructPattern>(inst_id)) {
      // A struct position keys NORMALIZED to the SCRUTINEE struct type's
      // full field set — never the pattern's own type, which is the subset:
      // one child per scrutinee field, in the scrutinee's canonical field
      // order (struct types canonicalize by field sequence, so every arm of
      // one statement sees the same order), with the keyed subpattern where
      // the pattern names the field and a synthetic `Wildcard` where it
      // does not. The trailing `_` never enters the key: comparison is by
      // matched value set, never source form. The normalization restores
      // the fixed-arity, identical-shape premise the slot-wise subsumption
      // walk (`UsefulnessKeySubsumes`, handle_match.cpp) rests on, which
      // field-subset patterns would otherwise break.
      if (!position.scrutinee_type_id.has_value()) {
        return std::nullopt;
      }
      auto struct_type = context.types().TryGetAsIfValid<SemIR::StructType>(
          context.types().GetUnqualifiedType(position.scrutinee_type_id));
      if (!struct_type) {
        return std::nullopt;
      }
      auto pattern_struct_type =
          context.types().TryGetAsIfValid<SemIR::StructType>(
              ExtractExpectedScrutineeType(context.sem_ir(),
                                           struct_pattern->type_id));
      if (!pattern_struct_type) {
        return std::nullopt;
      }
      auto element_ids = context.inst_blocks().Get(struct_pattern->elements_id);
      auto pattern_fields =
          context.struct_type_fields().Get(pattern_struct_type->fields_id);
      if (element_ids.size() != pattern_fields.size()) {
        return std::nullopt;
      }
      // The pattern's fields are index-aligned with its elements; key them
      // by name so the scrutinee-order walk below is order-free.
      Map<SemIR::NameId, SemIR::InstId> pattern_field_elements;
      for (auto [field, element_id] :
           llvm::zip_equal(pattern_fields, element_ids)) {
        pattern_field_elements.Insert(field.name_id, element_id);
      }
      auto scrutinee_fields =
          context.struct_type_fields().Get(struct_type->fields_id);
      key.push_back({.kind = Node::Kind::Struct,
                     .arity = static_cast<int32_t>(scrutinee_fields.size())});
      for (const auto& field : llvm::reverse(scrutinee_fields)) {
        auto element_id = SemIR::InstId::None;
        if (auto lookup = pattern_field_elements.Lookup(field.name_id)) {
          element_id = lookup.value();
        }
        worklist.push_back(
            {.inst_id = element_id,
             .scrutinee_type_id =
                 context.types().GetTypeIdForTypeInstId(field.type_inst_id)});
      }
      continue;
    }
    if (auto expr_pattern =
            context.insts().TryGetAs<SemIR::ExprPattern>(inst_id)) {
      // The leaf's evaluated constant, read exactly where the test pass
      // reads it (`DoMatchCaseExprPattern`): the region result's memoized
      // constant value — a read, never a re-evaluation. The test pass
      // already gated non-concrete results, and concrete results that are
      // neither `IntValue` nor `BoolLiteral`, behind a
      // TODO that aborts the arm, so the nullopt paths below are
      // defensive. The stored `IntId` is canonical by mathematical value
      // (toolchain/base/int.h), so key equality is `IntId` comparison:
      // `case 5` and `case 2 + 3` key equal, and distinct mathematical
      // values never collide. A bool constant leaf keys by its
      // `SemIR::BoolValue` as 0/1 (`TryGetCaseBoolConstant`, the shared
      // read the coverage recording uses too).
      const auto& region =
          context.expr_regions().Get(expr_pattern->expr_region_id);
      auto result_id = region.result_id;
      auto pattern_const_id = context.constant_values().Get(result_id);
      if (!pattern_const_id.is_concrete()) {
        return std::nullopt;
      }
      if (auto int_value = context.insts().TryGetAs<SemIR::IntValue>(
              context.constant_values().GetInstId(pattern_const_id))) {
        // Comparing a constant against an arbitrary type can run user code.
        MarkCoverageMaybeInvalidated(match);
        key.push_back(
            {.kind = Node::Kind::IntConst, .int_id = int_value->int_id});
        continue;
      }
      if (auto bool_value = TryGetCaseBoolConstant(context, inst_id)) {
        // Only a position of type `bool` has the closed domain `false` and
        // `true`; a `bool` constant matched against another type through
        // `EqWith` is one value of an open domain.
        bool is_bool_position =
            position.scrutinee_type_id.has_value() &&
            context.types().Is<SemIR::BoolType>(
                context.types().GetUnqualifiedType(position.scrutinee_type_id));
        // A comparison of two bools has the recorded result on an independent
        // value. On borrowed storage even a known pattern value can involve
        // temporaries whose destructors mutate the scrutinee between tests.
        bool stable =
            is_bool_position && context.types().Is<SemIR::BoolType>(
                                    context.insts().Get(result_id).type_id());
        if (stable && !match.has_scrutinee_copy) {
          stable = context.insts().Is<SemIR::BoolLiteral>(result_id) &&
                   region.block_ids.size() == 1;
          if (stable) {
            auto block = context.inst_blocks().Get(region.block_ids.front());
            stable = block.empty() ||
                     (block.size() == 1 && block.front() == result_id);
          }
        }
        if (!stable) {
          MarkCoverageMaybeInvalidated(match);
        }
        key.push_back({.kind = Node::Kind::BoolConst,
                       .index = bool_value->ToBool() ? 1 : 0,
                       .domain = is_bool_position ? 2 : 0});
        continue;
      }
      return std::nullopt;
    }
    // Any other pattern kind — a refutable `var` subtree, or a future
    // engine extension this walk does not know — yields no key: the arm
    // records nothing and diagnoses nothing, never a false positive. The
    // soft path is deliberate forward compatibility, not a CHECK.
    return std::nullopt;
  }
  return key;
}

auto MatchCasePatternHasBindings(Context& context, SemIR::InstId pattern_id)
    -> bool {
  llvm::SmallVector<SemIR::InstId> worklist = {pattern_id};
  while (!worklist.empty()) {
    auto inst_id = worklist.pop_back_val();
    if (auto tuple_pattern =
            context.insts().TryGetAs<SemIR::TuplePattern>(inst_id)) {
      llvm::append_range(worklist,
                         context.inst_blocks().Get(tuple_pattern->elements_id));
      continue;
    }
    if (auto struct_pattern =
            context.insts().TryGetAs<SemIR::StructPattern>(inst_id)) {
      llvm::append_range(
          worklist, context.inst_blocks().Get(struct_pattern->elements_id));
      continue;
    }
    if (auto var_pattern =
            context.insts().TryGetAs<SemIR::VarPattern>(inst_id)) {
      worklist.push_back(var_pattern->subpattern_id);
      continue;
    }
    if (context.insts().Is<SemIR::ValueBindingPattern>(inst_id) ||
        context.insts().Is<SemIR::RefBindingPattern>(inst_id)) {
      return true;
    }
  }
  return false;
}

auto MatchCasePatternHasVarPattern(Context& context, SemIR::InstId pattern_id)
    -> bool {
  llvm::SmallVector<SemIR::InstId> worklist = {pattern_id};
  while (!worklist.empty()) {
    auto inst_id = worklist.pop_back_val();
    if (context.insts().Is<SemIR::VarPattern>(inst_id)) {
      return true;
    }
    if (auto tuple_pattern =
            context.insts().TryGetAs<SemIR::TuplePattern>(inst_id)) {
      llvm::append_range(worklist,
                         context.inst_blocks().Get(tuple_pattern->elements_id));
      continue;
    }
    if (auto struct_pattern =
            context.insts().TryGetAs<SemIR::StructPattern>(inst_id)) {
      llvm::append_range(
          worklist, context.inst_blocks().Get(struct_pattern->elements_id));
    }
  }
  return false;
}

auto MatchCasePatternHasStructPattern(Context& context,
                                      SemIR::InstId pattern_id) -> bool {
  llvm::SmallVector<SemIR::InstId> worklist = {pattern_id};
  while (!worklist.empty()) {
    auto inst_id = worklist.pop_back_val();
    if (context.insts().Is<SemIR::StructPattern>(inst_id)) {
      return true;
    }
    if (auto tuple_pattern =
            context.insts().TryGetAs<SemIR::TuplePattern>(inst_id)) {
      llvm::append_range(worklist,
                         context.inst_blocks().Get(tuple_pattern->elements_id));
      continue;
    }
    if (auto var_pattern =
            context.insts().TryGetAs<SemIR::VarPattern>(inst_id)) {
      worklist.push_back(var_pattern->subpattern_id);
    }
  }
  return false;
}

auto EmitChoicePayloadFieldAccess(Context& context, SemIR::LocId loc_id,
                                  SemIR::InstId scrutinee_id,
                                  int32_t payload_field_index)
    -> SemIR::InstId {
  auto payload_info =
      GetChoicePayloadInfo(context, context.insts().Get(scrutinee_id).type_id(),
                           payload_field_index);
  CARBON_CHECK(payload_info, "Payload arm without payload field");
  auto payload_ref_id = AddInst<SemIR::ClassElementAccess>(
      context, loc_id,
      {.type_id = payload_info->payload_region_type_id,
       .base_id = scrutinee_id,
       .index = SemIR::ElementIndex(1)});
  return AddInst<SemIR::ClassElementAccess>(
      context, loc_id,
      {.type_id = payload_info->payload_tuple_type_id,
       .base_id = payload_ref_id,
       .index = SemIR::ElementIndex(payload_field_index)});
}

// Folds the per-leaf conditions the test pass collected into the arm's
// single boolean condition. A `None` condition (an unsupported-shape TODO
// was diagnosed) aborts the arm, and an errored condition poisons the whole
// fold, so the arm's coverage recording (`EmitCaseArmTestAndBind`,
// handle_match.cpp) still notes the error arm. Multiple conditions
// fold as a flat `and` over already-computed bools — the short-circuit
// `BranchIf`/`block_arg` shape of the `and` operator
// (handle_operator.cpp), built after every condition was emitted eagerly
// into the entry block. The element reads are total and the case expressions
// are constants, so this differs from the design's left-to-right short-circuit
// only in the temporaries of an expression after one that didn't match, which
// are made and destroyed all the same.
static auto FoldMatchCaseConditions(Context& context, Parse::NodeId node_id,
                                    llvm::ArrayRef<SemIR::InstId> cond_ids)
    -> SemIR::InstId {
  bool has_error = false;
  for (auto cond_id : cond_ids) {
    if (!cond_id.has_value()) {
      return SemIR::InstId::None;
    }
    has_error |= cond_id == SemIR::ErrorInst::InstId;
  }
  if (has_error) {
    return SemIR::ErrorInst::InstId;
  }
  if (cond_ids.empty()) {
    // A wholly-irrefutable tree: every subtree pruned, so the arm always
    // matches — the same constant-true condition a binding arm contributes.
    return MakeBoolLiteral(context, SemIR::LocId(node_id),
                           SemIR::BoolValue::True);
  }
  auto result_id = cond_ids.front();
  for (auto cond_id : cond_ids.drop_front()) {
    auto bool_type_id = context.insts().Get(result_id).type_id();
    auto short_circuit_result_id = AddInst<SemIR::BoolLiteral>(
        context, node_id,
        {.type_id = bool_type_id, .value = SemIR::BoolValue::False});
    auto rhs_block_id =
        AddDominatedBlockAndBranchIf(context, node_id, result_id);
    auto end_block_id = AddDominatedBlockAndBranchWithArg(
        context, node_id, short_circuit_result_id);
    context.inst_block_stack().Pop();
    context.inst_block_stack().Push(end_block_id);
    context.inst_block_stack().Push(rhs_block_id);
    context.region_stack().AddToRegion(rhs_block_id, node_id);
    // The next condition is already computed in the entry block, so the
    // rhs block only forwards it.
    AddInst<SemIR::BranchWithArg>(
        context, node_id, {.target_id = end_block_id, .arg_id = cond_id});
    context.inst_block_stack().Pop();
    context.region_stack().AddToRegion(end_block_id, node_id);
    auto folded_id = AddInst<SemIR::BlockArg>(
        context, node_id, {.type_id = bool_type_id, .block_id = end_block_id});
    SetBlockArgResultBeforeConstantUse(context, folded_id, result_id, cond_id,
                                       short_circuit_result_id);
    result_id = folded_id;
  }
  return result_id;
}

// Returns the kind of conversion to perform on the scrutinee when matching the
// given pattern. Note that this returns `NoOp` for `var` patterns, because
// their conversion needs special handling, prior to any general-purpose
// conversion that would use this function.
static auto ConversionKindFor(SemIR::Inst pattern, MatchContext::WorkItem entry)
    -> ConversionTarget::Kind {
  CARBON_KIND_SWITCH(pattern) {
    case SemIR::VarParamPattern::Kind:
    case SemIR::VarPattern::Kind:
      // See function comment.
    case SemIR::OutParamPattern::Kind:
      // OutParamPattern conversion is handled by the enclosing
      // ReturnSlotPattern.
    case SemIR::WrapperBindingPattern::Kind:
      // WrapperBindingPattern conversion is handled by its subpattern.
      return ConversionTarget::Kind::NoOp;
    case SemIR::RefBindingPattern::Kind:
      return ConversionTarget::Kind::DurableRef;
    case SemIR::RefParamPattern::Kind:
      return entry.allow_unmarked_ref ? ConversionTarget::Kind::UnmarkedRefParam
                                      : ConversionTarget::Kind::RefParam;
    case SemIR::SymbolicBindingPattern::Kind:
    case SemIR::ValueBindingPattern::Kind:
    case SemIR::ValueParamPattern::Kind:
      return ConversionTarget::Kind::Value;
    default:
      CARBON_FATAL("Unexpected pattern kind in {0}", pattern);
  }
}

auto MatchContext::DoPreWork(State state,
                             SemIR::AnyBindingPattern binding_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  if (std::holds_alternative<MatchCaseState*>(state)) {
    // The refutable test pass prunes at binding patterns: bindings are
    // irrefutable and contribute no condition, and descending into them here
    // would consume their `bind_name_map` entries, which the bind pass still
    // needs.
    return;
  }
  bool scheduled_post_work = false;
  if (!std::holds_alternative<CallerState*>(state)) {
    results_stack_.PushArray();
    AddAsPostWork(entry);
    scheduled_post_work = true;
  } else {
    CARBON_CHECK(!need_subpattern_results());
  }
  if (binding_pattern.kind == SemIR::WrapperBindingPattern::Kind) {
    AddWork({.pattern_id = binding_pattern.subpattern_id,
             .work = PreWork{.scrutinee_id = scrutinee_id},
             .allow_unmarked_ref = entry.allow_unmarked_ref});
  } else if (scheduled_post_work) {
    // PostWork expects a result to bind the name to. If we scheduled PostWork,
    // but didn't schedule PreWork for a subpattern, the name should be bound to
    // the scrutinee.
    results_stack_.AppendToTop(scrutinee_id);
  }
}

// Check the converted value, not the operand. For example, reading a
// variable through a constant reference can produce a runtime value.
static auto CheckedLetInitializer(Context& context, SemIR::InstId value_id,
                                  SemIR::TypeId type_id) -> SemIR::InstId {
  auto value = context.constant_values().Get(value_id);
  if (!value.is_constant()) {
    CARBON_DIAGNOSTIC(CompileTimeLetRequiresConstant, Error,
                      "initializer of compile-time `let` is not a constant");
    context.emitter().Emit(value_id, CompileTimeLetRequiresConstant);
    return SemIR::ErrorInst::InstId;
  }
  if (value == SemIR::ErrorInst::ConstantId) {
    return SemIR::ErrorInst::InstId;
  }
  if (value.is_symbolic()) {
    context.TODO(value_id, "dependent compile-time `let` initializer");
    return SemIR::ErrorInst::InstId;
  }
  auto constant_id = context.constant_values().GetInstId(value);
  auto integer = context.insts().TryGetAs<SemIR::IntValue>(constant_id);
  if (!integer || integer->type_id != type_id) {
    context.TODO(value_id, "non-integer compile-time `let` value");
    return SemIR::ErrorInst::InstId;
  }
  return constant_id;
}

auto MatchContext::DoPostWork(State state,
                              SemIR::AnyBindingPattern binding_pattern,
                              WorkItem entry) -> void {
  CARBON_CHECK(!std::holds_alternative<CallerState*>(state));
  if (std::holds_alternative<ThunkState*>(state)) {
    // The subpattern's result is this pattern's result.
    results_stack_.AppendToTop(PopResult());
    return;
  }

  auto expected_type_id = GetExpectedScrutineeTypeInSpecific(
      context_, entry.pattern_id, specific_id_stack_.back());
  auto value_id = PopResult();
  if (value_id.has_value()) {
    value_id = Convert(context_, SemIR::LocId(value_id), value_id,
                       {.kind = ConversionKindFor(binding_pattern, entry),
                        .type_id = expected_type_id});
  } else {
    CARBON_CHECK(binding_pattern.kind == SemIR::SymbolicBindingPattern::Kind);
  }

  if (need_subpattern_results()) {
    results_stack_.AppendToTop(value_id);
  }

  if (specific_id_stack_.size() > 1) {
    // TODO: Is this dead code? It's not reached in any of our tests.

    // If anything has been pushed onto the specific stack, that means
    // that `binding_pattern` is a constant inst. The bindings for constant
    // insts are not precomputed (see the documentation for bind_name_map), so
    // we have to emit a new one here.
    context_.inst_block_stack().AddInstId(
        AddBindingForPattern(context_, SemIR::LocId(entry.pattern_id),
                             binding_pattern, expected_type_id, value_id));
    return;
  }

  auto* local_state = std::get_if<LocalState*>(&state);
  bool in_global_init = local_state && (*local_state)->in_global_init;

  // We're logically consuming this map entry, so we invalidate it in order
  // to avoid accidentally consuming it twice.
  auto [bind_name_id, type_expr_region_id] =
      std::exchange(context_.bind_name_map().Lookup(entry.pattern_id).value(),
                    {.bind_name_id = SemIR::InstId::None,
                     .type_expr_region_id = SemIR::ExprRegionId::None});
  if (type_expr_region_id.has_value()) {
    // For a global binding, put the type expression in the file block, not in
    // the global_init function.
    if (in_global_init) {
      context_.global_init().Suspend();
    }

    InsertHere(context_, type_expr_region_id);

    if (in_global_init) {
      context_.global_init().Resume();
    }
  }
  CARBON_CHECK(bind_name_id.has_value(), "bind_name_map entry used twice");

  // For a global binding, put the binding in the file block if it's constant.
  // Otherwise it needs to go in the global_init block so that it can see the
  // non-constant value.
  bool suspend_global_init =
      in_global_init && context_.constant_values().Get(value_id).is_constant();
  if (suspend_global_init) {
    context_.global_init().Suspend();
  }

  auto bind_name = context_.insts().GetAs<SemIR::AnyBinding>(bind_name_id);
  CARBON_CHECK(!bind_name.value_id.has_value());
  if (local_state &&
      binding_pattern.kind == SemIR::SymbolicBindingPattern::Kind) {
    value_id = CheckedLetInitializer(context_, value_id, expected_type_id);
    if (value_id == SemIR::ErrorInst::InstId) {
      bind_name.type_id = SemIR::ErrorInst::TypeId;
    }
  }
  bind_name.value_id = value_id;
  ReplaceInstBeforeConstantUse(context_, bind_name_id, bind_name);
  context_.inst_block_stack().AddInstId(bind_name_id);

  if (suspend_global_init) {
    context_.global_init().Resume();
  }
}

// Returns the inst kind to use for the parameter corresponding to the given
// parameter pattern.
static auto ParamKindFor(SemIR::Inst param_pattern) -> SemIR::InstKind {
  CARBON_KIND_SWITCH(param_pattern) {
    case SemIR::OutParamPattern::Kind:
      return SemIR::OutParam::Kind;
    case SemIR::RefParamPattern::Kind:
    case SemIR::VarParamPattern::Kind:
      return SemIR::RefParam::Kind;
    case SemIR::ValueParamPattern::Kind:
      return SemIR::ValueParam::Kind;
    default:
      CARBON_FATAL("Unexpected param pattern kind: {0}", param_pattern);
  }
}

auto MatchContext::DoPreWork(State state, SemIR::AnyParamPattern param_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  AddAsPostWork(entry);
  auto expected_type_id = GetExpectedScrutineeTypeInSpecific(
      context_, entry.pattern_id, specific_id_stack_.back());

  // If `param_pattern` is a `VarParamPattern`, match it as a `VarPattern` here,
  // and then as a `RefParamPattern` below.
  if (param_pattern.kind == SemIR::VarParamPattern::Kind) {
    scrutinee_id =
        DoVarPreWorkImpl(state, expected_type_id, scrutinee_id, entry);
    entry.allow_unmarked_ref = true;
  }

  CARBON_KIND_SWITCH(state) {
    case CARBON_KIND(CallerState* caller_state): {
      CARBON_CHECK(scrutinee_id.has_value());
      if (scrutinee_id == SemIR::ErrorInst::InstId) {
        caller_state->call_args.push_back(SemIR::ErrorInst::InstId);
      } else {
        auto arg_loc =
            GetInstLocationOrFallback(context_, scrutinee_id, loc_id_);
        auto arg_type_id = context_.insts().Get(scrutinee_id).type_id();
        bool forward_pointer =
            caller_state->cpp_callee &&
            param_pattern.kind == SemIR::RefParamPattern::Kind &&
            IsCppForwardedPointer(context_, *caller_state->cpp_callee,
                                  caller_state->call_args.size(), arg_type_id,
                                  expected_type_id) &&
            // The thunk still needs the imported parameter's representation.
            TryToCompleteType(context_, expected_type_id, arg_loc);
        auto arg_id = Convert(
            context_, arg_loc, scrutinee_id,
            {.kind = ConversionKindFor(param_pattern, entry),
             .type_id = forward_pointer ? arg_type_id : expected_type_id,
             .is_cpp_argument = caller_state->cpp_callee != nullptr});
        if (forward_pointer && arg_id != SemIR::ErrorInst::InstId) {
          // Keep the reference to the original pointer. The specialization
          // can also be called with an Optional, with the same pointer ABI.
          arg_id = AddInst<SemIR::AsCompatible>(
              context_, arg_loc,
              {.type_id = expected_type_id, .source_id = arg_id});
        }
        caller_state->call_args.push_back(arg_id);
      }
      // Do not traverse farther or schedule PostWork, because the caller side
      // of the pattern ends here.
      break;
    }
    case CARBON_KIND(CalleeState* callee_state): {
      SemIR::Inst param =
          SemIR::AnyParam{.kind = ParamKindFor(param_pattern),
                          .type_id = expected_type_id,
                          .index = callee_state->index.Allocate(),
                          .pretty_name_id = SemIR::GetPrettyNameFromPatternId(
                              context_.sem_ir(), entry.pattern_id)};
      auto loc_id = SemIR::LocId(entry.pattern_id);
      auto param_id = SemIR::InstId::None;
      // TODO: find a way to avoid this boilerplate.
      CARBON_KIND_SWITCH(param) {
        case CARBON_KIND(SemIR::OutParam out_param): {
          param_id = AddInst(context_, loc_id, out_param);
          break;
        }
        case CARBON_KIND(SemIR::RefParam ref_param): {
          param_id = AddInst(context_, loc_id, ref_param);
          break;
        }
        case CARBON_KIND(SemIR::ValueParam value_param): {
          param_id = AddInst(context_, loc_id, value_param);
          break;
        }
        default:
          CARBON_FATAL("Unexpected parameter kind");
      }
      if (auto var_param_pattern =
              context_.insts().TryGetAs<SemIR::VarParamPattern>(
                  entry.pattern_id)) {
        AddWork({.pattern_id = var_param_pattern->subpattern_id,
                 .work = PreWork{.scrutinee_id = param_id},
                 .allow_unmarked_ref = entry.allow_unmarked_ref});
      } else {
        if (need_subpattern_results()) {
          results_stack_.AppendToTop(param_id);
        }
      }

      callee_state->PushCallParamPattern(context_, loc_id, entry.pattern_id,
                                         specific_id_stack_.back());
      callee_state->call_params.push_back(param_id);
      break;
    }
    case CARBON_KIND(ThunkState* thunk_state): {
      // The parameter is the argument. In particular, the parts that the
      // subpattern of a `var` pattern binds are not needed.
      results_stack_.AppendToTop(thunk_state->outer_call_args.consume_front());
      break;
    }
    case CARBON_KIND(LocalState* _): {
      CARBON_FATAL("Found ValueParamPattern during local pattern match");
    }
    case CARBON_KIND(MatchCaseState* _): {
      CARBON_FATAL("Found ValueParamPattern during match case pattern match");
    }
  }
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::AnyParamPattern /*param_pattern*/,
                              WorkItem /*entry*/) -> void {
  // No-op: the subpattern's result is this pattern's result. Note that if
  // there were any post-work corresponding to DoVarPreWorkImpl, that work
  // would have to be done here.
}

auto MatchContext::DoPreWork(State state, SemIR::ExprPattern expr_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  if (auto** match_case_state = std::get_if<MatchCaseState*>(&state)) {
    results_stack_.AppendToTop(DoMatchCaseExprPattern(
        **match_case_state, expr_pattern, entry.pattern_id, scrutinee_id));
    return;
  }
  if (auto** local_state = std::get_if<LocalState*>(&state);
      local_state && (*local_state)->in_match_case_bind) {
    // The bind pass of a `match` `case` arm prunes at expression leaves:
    // the test pass owns their regions (each region splices exactly once)
    // and already emitted their conditions.
    return;
  }
  context_.TODO(entry.pattern_id, "expression pattern");
}

auto MatchContext::DoMatchCaseExprPattern(
    const MatchCaseState& match_case_state, SemIR::ExprPattern expr_pattern,
    SemIR::InstId pattern_id, SemIR::InstId scrutinee_id) -> SemIR::InstId {
  const auto& case_context = context_.match_case_stack().back();
  auto introducer_node_id = case_context.introducer_node_id;
  auto case_node_id = match_case_state.case_node_id;
  auto result_id =
      context_.expr_regions().Get(expr_pattern.expr_region_id).result_id;
  auto scrutinee_type_id = context_.insts().Get(scrutinee_id).type_id();

  if (IsMatchableChoiceType(context_, scrutinee_type_id)) {
    // A choice scrutinee.
    auto result_type_id = context_.insts().Get(result_id).type_id();
    if (result_type_id == SemIR::ErrorInst::TypeId) {
      // The pattern failed to check; a diagnostic was already produced.
      InsertHere(context_, expr_pattern.expr_region_id);
      return SemIR::ErrorInst::InstId;
    }
    if (result_id == case_context.designator_root_id) {
      // The whole pattern is a leading-dot designator naming a payload-free
      // alternative constant of the scrutinee's choice type, resolved against
      // the scrutinee's choice scope (see `AlternativePattern` in
      // handle_match.cpp); compare its discriminant against the scrutinee's
      // discriminant field. The discriminant value comes from the choice's
      // name-to-index metadata, resolved into the case-arm context at
      // pattern-check time.
      CARBON_CHECK(context_.types().GetUnqualifiedType(result_type_id) ==
                       context_.types().GetUnqualifiedType(scrutinee_type_id),
                   "Alternative constant type differs from scrutinee type");
      if (!case_context.alternative) {
        // An alternative without name-to-index metadata, such as in a generic
        // context, is not supported yet. The scrutinee gate rejects those
        // shapes already, so this is defense-in-depth: diagnose rather than
        // crash. Named for the pattern, not the scrutinee: the scrutinee passed
        // its gate, and it is this case pattern's alternative that has no
        // usable shape.
        context_.TODO(
            case_node_id,
            "match case pattern on unsupported choice alternative shape");
        return SemIR::InstId::None;
      }
      InsertHere(context_, expr_pattern.expr_region_id);
      auto disc_type_id =
          GetChoiceDiscriminantType(context_, scrutinee_type_id);
      if (!disc_type_id) {
        // A single-alternative choice has the empty-tuple discriminant —
        // nothing to test, so the arm is always taken, the same constant-true
        // condition an irrefutable binding arm contributes.
        return MakeBoolLiteral(context_, SemIR::LocId(case_node_id),
                               SemIR::BoolValue::True);
      }
      return EmitChoiceDiscriminantTest(context_, case_node_id, scrutinee_id,
                                        *disc_type_id,
                                        case_context.alternative->index);
    }
    if (context_.types().Is<SemIR::FunctionType>(result_type_id) ||
        context_.types().GetUnqualifiedType(result_type_id) ==
            context_.types().GetUnqualifiedType(scrutinee_type_id)) {
      // For example `case IntResult.Failure`: only the leading-dot spelling is
      // supported; the qualified form is not implemented yet.
      context_.TODO(introducer_node_id,
                    "qualified alternative pattern in match case");
      return SemIR::InstId::None;
    }
    // Any other expression pattern against a choice scrutinee — for example
    // `case 5` — names no alternative of the scrutinee's choice type. The
    // design compares it with `==`, which the supported choices do not
    // implement; it stays behind a dedicated TODO.
    context_.TODO(introducer_node_id,
                  "match case expression pattern on a choice scrutinee that "
                  "is not an alternative");
    return SemIR::InstId::None;
  }

  // An integer or bool scrutinee — the whole case pattern, or one element
  // of a tuple case pattern or alternative payload against the element's
  // scrutinee.
  if (context_.insts().Get(result_id).type_id() == SemIR::ErrorInst::TypeId &&
      pattern_id != match_case_state.root_pattern_id) {
    // A non-root pattern expression failed to check; a diagnostic was already
    // produced (for example a payload designator without `.Self`). The errored
    // leaf poisons the arm's condition and checking continues. A root case
    // expression must instead fall through to the constant-integer TODO below,
    // which aborts checking — the behavior operators/fail_question.carbon pins.
    InsertHere(context_, expr_pattern.expr_region_id);
    return SemIR::ErrorInst::InstId;
  }

  // Any case expression whose constant value is a concrete `IntValue` or
  // `BoolLiteral` is admitted, whatever its declared type: classification is by
  // the checked expression's constant representation, never its syntax, so
  // `case -1` and `case 2 + 3` work the same way as `case 5`, and a constant of
  // an int-adapter class type is admitted too — if its type is not
  // `EqWith`-compatible with the scrutinee, the comparison below produces a
  // real missing-impl operator diagnostic. The same holds for a TYPE-mismatched
  // bool/int constant (`case true` on an `i32` scrutinee, `case 5` on a bool
  // scrutinee): it reaches the `==` build and diagnoses the missing `EqWith`
  // impl, by design, not a TODO. Everything else — non-constant expressions,
  // symbolic constants, and constants not represented as `IntValue` or
  // `BoolLiteral` — stays behind the SemanticsTodo. Note that `let` bindings
  // bind value-category results and so are not constants (see `WrapperBinding`
  // in eval_inst.cpp); a case naming one stays behind it too.
  auto pattern_const_id = context_.constant_values().Get(result_id);
  auto const_inst_id = context_.constant_values().GetInstId(pattern_const_id);
  if (!pattern_const_id.is_concrete() ||
      !(context_.insts().Is<SemIR::IntValue>(const_inst_id) ||
        context_.insts().Is<SemIR::BoolLiteral>(const_inst_id))) {
    context_.TODO(introducer_node_id,
                  "match case expression pattern that is not a constant "
                  "integer or `bool`");
    return SemIR::InstId::None;
  }

  // Splice the pattern's expression into the test block, then build the arm's
  // condition — docs/design/pattern_matching.md mandates the operand order
  // for expression patterns: "The scrutinee is compared with the expression
  // using the `==` operator: _expression_ `==` _scrutinee_" — the same way as
  // the infix `==` operator: the `EqWith` interface takes a single argument
  // that is the type of the RHS operand.
  auto expr_id = InsertHere(context_, expr_pattern.expr_region_id);
  // Every expression-pattern region closes with a value-category result:
  // tuple elements convert inside `EndExprRegionForPattern` (pattern.cpp)
  // and root case expressions inside `FinishCasePattern`
  // (handle_match.cpp), so this conversion is defense-in-depth for any
  // future region producer that does not uphold that invariant — an
  // initializing result spliced here would make the `splice_block` itself
  // an initializing expression, which the SemIR formatter rejects (see
  // `FindStorageArgForInitializer`).
  if (SemIR::IsInitializerCategory(
          SemIR::GetExprCategory(context_.sem_ir(), expr_id))) {
    expr_id = ConvertToValueExpr(context_, expr_id);
  }
  SemIR::InstId args[] = {context_.types().GetTypeInstId(scrutinee_type_id)};
  auto eq_id = BuildBinaryOperator(context_, case_node_id,
                                   {.interface_name = CoreIdentifier::EqWith,
                                    .interface_args_ref = args,
                                    .op_name = CoreIdentifier::Equal},
                                   expr_id, scrutinee_id);
  return ConvertToBoolValue(context_, case_node_id, eq_id);
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::ExprPattern /*expr_pattern*/,
                              WorkItem /*entry*/) -> void {}

auto MatchContext::DoPreWork(State /*state*/, SemIR::FieldDecl field_decl,
                             SemIR::InstId scrutinee_id, WorkItem /*entry*/)
    -> void {
  if (!scrutinee_id.has_value()) {
    return;
  }

  if (field_decl.type_id == SemIR::ErrorInst::TypeId) {
    context_.fields().Get(field_decl.field_id).initializer_id =
        SemIR::ErrorInst::InstId;
    return;
  }

  // Get the field initializer.
  auto unbound_element_type = context_.insts().GetAs<SemIR::UnboundElementType>(
      context_.types().GetTypeInstId(field_decl.type_id));
  auto element_type = context_.types().GetTypeIdForTypeInstId(
      unbound_element_type.element_type_inst_id);
  auto converted_id = ConvertToValueOfType(context_, SemIR::LocId(scrutinee_id),
                                           scrutinee_id, element_type,
                                           /*diagnose=*/true);

  // Store the field's initializer.
  context_.fields().Get(field_decl.field_id).initializer_id = converted_id;
}

auto MatchContext::DoPreWork(State state,
                             SemIR::ReturnSlotPattern return_slot_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  if (std::holds_alternative<CalleeState*>(state)) {
    CARBON_CHECK(!scrutinee_id.has_value());
    results_stack_.PushArray();
    AddAsPostWork(entry);
  }
  AddWork({.pattern_id = return_slot_pattern.subpattern_id,
           .work = PreWork{.scrutinee_id = scrutinee_id},
           .allow_unmarked_ref = entry.allow_unmarked_ref});
}

auto MatchContext::DoPostWork(State state,
                              SemIR::ReturnSlotPattern /*return_slot_pattern*/,
                              WorkItem entry) -> void {
  CARBON_CHECK(std::holds_alternative<CalleeState*>(state));
  auto type_id = GetExpectedScrutineeTypeInSpecific(context_, entry.pattern_id,
                                                    specific_id_stack_.back());
  auto return_slot_id = AddInst<SemIR::ReturnSlot>(
      context_, SemIR::LocId(entry.pattern_id),
      {.type_id = type_id,
       .type_inst_id = context_.types().GetTypeInstId(type_id),
       .storage_id = PopResult()});
  bool already_in_lookup =
      context_.scope_stack()
          .LookupOrAddName(SemIR::NameId::ReturnSlot, return_slot_id)
          .has_value();
  CARBON_CHECK(!already_in_lookup);
  if (need_subpattern_results()) {
    results_stack_.AppendToTop(return_slot_id);
  }
}

auto MatchContext::DoPreWork(State state, SemIR::VarPattern var_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  if (std::holds_alternative<MatchCaseState*>(state)) {
    // A `var` wrapping a refutable subtree is not supported — pruning it
    // would silently skip its element tests — so it diagnoses here rather
    // than descending (binding-free `var` patterns are gated earlier, in
    // handle_let_and_var.cpp).
    if (!IsIrrefutableMatchCasePattern(context_, entry.pattern_id)) {
      context_.TODO(context_.match_case_stack().back().introducer_node_id,
                    "match `case` pattern other than an integer literal, or "
                    "a case guard");
      results_stack_.AppendToTop(SemIR::InstId::None);
      return;
    }
    // A `var` wrapping a subtree that CONTAINS a struct pattern is gated
    // out too: the match-bind pass initializes on-demand storage of the
    // `var` subtree's own expected scrutinee type by conversion, and for a
    // field-subset struct subtree that storage type drops scrutinee
    // fields, so `ConvertStructToStructOrClass` could only produce the
    // design-contradicting unexpected-field error. Field-level `var` bindings
    // (`.a = var n: i32`) are supported: their storage is the field's own
    // scalar type, no aggregate conversion.
    if (MatchCasePatternHasStructPattern(context_, entry.pattern_id)) {
      context_.TODO(context_.match_case_stack().back().introducer_node_id,
                    "match `case` pattern other than an integer literal, or "
                    "a case guard");
      results_stack_.AppendToTop(SemIR::InstId::None);
      return;
    }
    // An admitted `var` case pattern wraps a wholly irrefutable subtree, which
    // belongs to the bind pass (storage is emitted on demand there; see
    // `DoVarPreWorkImpl`). The test pass descends WITHOUT emitting anything:
    // the subtree's bindings prune and contribute no condition, so the walk's
    // only job below is the scrutinee-typed tuple shape checks — non-tuple
    // scrutinee and arity — which a bare tuple root gets from this same walk.
    AddWork({.pattern_id = var_pattern.subpattern_id,
             .work = PreWork{.scrutinee_id = scrutinee_id},
             .allow_unmarked_ref = true});
    return;
  }
  if (auto** local_state = std::get_if<LocalState*>(&state);
      local_state && (*local_state)->in_match_case_bind &&
      MatchCasePatternHasStructPattern(context_, entry.pattern_id)) {
    // The match-bind entry's own `var`-wrapping-struct gate: a wholly
    // irrefutable `var` ELEMENT is pruned by the TEST pass before its
    // `DoPreWork` ever runs, so the `MatchCaseState` gate above is never
    // reached for it, and without this gate `DoVarPreWorkImpl` below would
    // build on-demand storage typed by the subset struct type and diagnose the
    // wrong, design-contradicting unexpected-field conversion error. Same TODO
    // string as the gate above; located at the offending subpattern, because an
    // unguarded arm's case context is already popped when its bind pass runs
    // (see `DoMatchCaseTuplePreWork`).
    context_.TODO(entry.pattern_id,
                  "match `case` pattern other than an integer literal, or "
                  "a case guard");
    return;
  }
  auto expected_type_id = GetExpectedScrutineeTypeInSpecific(
      context_, entry.pattern_id, specific_id_stack_.back());
  auto new_scrutinee_id =
      DoVarPreWorkImpl(state, expected_type_id, scrutinee_id, entry);
  if (need_subpattern_results()) {
    AddAsPostWork(entry);
  }
  AddWork({.pattern_id = var_pattern.subpattern_id,
           .work = PreWork{.scrutinee_id = new_scrutinee_id},
           .allow_unmarked_ref = true});
}

auto MatchContext::DoVarPreWorkImpl(State state, SemIR::TypeId expected_type_id,
                                    SemIR::InstId scrutinee_id,
                                    WorkItem entry) const -> SemIR::InstId {
  CARBON_KIND_SWITCH(state) {
    case CARBON_KIND(CalleeState* _): {
      // We're emitting pattern-match IR for the callee, but we're still on
      // the caller side of the pattern, so we traverse without emitting any
      // insts.
      return scrutinee_id;
    }
    case CARBON_KIND(ThunkState* _): {
      return scrutinee_id;
    }
    case CARBON_KIND(LocalState* local_state): {
      // In a `var`/`let` declaration, the `VarStorage` inst is created before
      // we start pattern matching. In the match-bind pass of a `match` `case`
      // arm it is instead emitted here, on demand: the arm's full-pattern frame
      // is popped before the bind pass runs and match arms have no pattern
      // initializer to arm the frame's storage index, so the frame-indexed
      // lookup is unusable. The storage lands in the arm's body block, giving
      // each arm its own object — `var` case bindings are not aliased across
      // arms (docs/design/pattern_matching.md, "Pattern match control flow") —
      // destroyed with the arm scope's cleanups.
      auto storage_id = local_state->in_match_case_bind
                            ? GetOrAddVarStorage(context_, entry.pattern_id,
                                                 /*is_returned_var=*/false)
                            : context_.full_pattern_stack().GetLocalVarStorage(
                                  entry.pattern_id);
      if (scrutinee_id.has_value()) {
        SemIR::InstId init_id = SemIR::InstId::None;
        if (local_state->in_match_case_bind) {
          // `InitializeExisting`'s body minus its raw-index dominance CHECK
          // (convert.cpp), which approximates "storage dominates the
          // initializer insts" by inst creation order: the on-demand
          // storage above post-dates the scrutinee inst by construction,
          // but the scrutinee reaches this pass as a value or reference
          // expression (`MatchCondition` value-converts it), so `Convert`
          // emits fresh initialization insts here — after the storage,
          // which therefore dominates them — and never back-patches the
          // scrutinee's own storage argument (convert.h's dominance
          // requirement). The CHECK's false positive, not a dominance bug.
          PendingBlock target_block(&context_);
          init_id =
              Convert(context_, SemIR::LocId(entry.pattern_id), scrutinee_id,
                      {.kind = ConversionTarget::Kind::Initializing,
                       .type_id = context_.insts().Get(storage_id).type_id(),
                       .storage_id = storage_id,
                       .storage_access_block = &target_block});
        } else {
          init_id = InitializeExisting(context_, SemIR::LocId(entry.pattern_id),
                                       storage_id, scrutinee_id,
                                       /*for_return=*/false);
        }
        // TODO: It's a bit weird to use an `Assign` instruction to model
        // initialization. Consider adding a different instruction for this
        // purpose.
        AddInst<SemIR::Assign>(context_, SemIR::LocId(entry.pattern_id),
                               {.lhs_id = storage_id, .rhs_id = init_id});
      }
      return storage_id;
    }
    case CARBON_KIND(CallerState* caller): {
      if (caller->forward_var_args) {
        return scrutinee_id;
      }
      // The argument initializes the parameter's storage at the parameter's
      // location, so a diagnostic from that also notes the argument. An
      // argument with no location of its own, such as one a thunk forwards,
      // gets no note.
      auto arg_loc_id = context_.insts().GetCanonicalLocId(scrutinee_id);
      Diagnostics::ContextScope diagnostic_context(
          &context_.emitter(), [&](auto& builder) {
            if (!arg_loc_id.has_value()) {
              return;
            }
            CARBON_DIAGNOSTIC_LABEL(InCallArgForVarParam,
                                    "argument passed here");
            builder.Attach(arg_loc_id, InCallArgForVarParam);
          });
      // TODO: This variable's lifetime should end at the end of the call or the
      // full-expression. We don't use a temporary here, because temporaries are
      // treated as being immutable.
      PendingBlock storage_block(&context_);
      auto storage_id = storage_block.AddInstWithCleanup<SemIR::VarStorage>(
          SemIR::LocId(entry.pattern_id),
          {.type_id = expected_type_id, .pattern_id = entry.pattern_id});
      auto init_result = Initialize(
          context_, SemIR::LocId(entry.pattern_id),
          // Disable broken lint that suggests a "fix" that doesn't compile.
          // NOLINTNEXTLINE(performance-move-const-arg)
          std::move(storage_id), std::move(storage_block), scrutinee_id);
      // TODO: Consider instead creating something like a `Temporary`
      // instruction that returns a reference so that constant evaluation can
      // obtain the value of the var parameter.
      AddInst<SemIR::Assign>(
          context_, SemIR::LocId(entry.pattern_id),
          {.lhs_id = init_result.storage_id, .rhs_id = init_result.init_id});
      return init_result.storage_id;
    }
    case CARBON_KIND(MatchCaseState* _): {
      // Unreachable: the test pass prunes or diagnoses at `VarPattern`
      // before reaching here (see the `MatchCaseState` branch in the
      // `VarPattern` pre-work), and param patterns — the other caller —
      // cannot appear in `case` arms.
      CARBON_FATAL("Found VarPattern during match case pattern match");
    }
  }
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::VarPattern /*var_pattern*/,
                              WorkItem /*entry*/) -> void {
  // No-op: the subpattern's result is this pattern's result.
}

auto MatchContext::DoPreWork(State state, SemIR::TuplePattern tuple_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  if (std::holds_alternative<MatchCaseState*>(state)) {
    DoMatchCaseTuplePreWork(tuple_pattern, scrutinee_id, entry,
                            /*is_test_pass=*/true);
    return;
  }
  if (auto** local_state = std::get_if<LocalState*>(&state);
      local_state && (*local_state)->in_match_case_bind) {
    DoMatchCaseTuplePreWork(tuple_pattern, scrutinee_id, entry,
                            /*is_test_pass=*/false);
    return;
  }
  auto subpattern_ids = context_.inst_blocks().Get(tuple_pattern.elements_id);
  if (tuple_pattern.type_id == SemIR::ErrorInst::TypeId) {
    AddWorkAfterError(state, subpattern_ids, entry);
    return;
  }
  if (need_subpattern_results()) {
    results_stack_.PushArray();
    AddAsPostWork(entry);
  }
  auto add_all_subscrutinees =
      [&](llvm::ArrayRef<SemIR::InstId> subscrutinee_ids) {
        for (auto [subpattern_id, subscrutinee_id] :
             llvm::reverse(llvm::zip_equal(subpattern_ids, subscrutinee_ids))) {
          AddWork({.pattern_id = subpattern_id,
                   .work = PreWork{.scrutinee_id = subscrutinee_id},
                   .allow_unmarked_ref = entry.allow_unmarked_ref});
        }
      };
  if (!scrutinee_id.has_value()) {
    CARBON_CHECK(std::holds_alternative<CalleeState*>(state) ||
                 std::holds_alternative<ThunkState*>(state));
    // If we don't have a scrutinee yet, we're still on the caller side of the
    // pattern, so the subpatterns don't have a scrutinee either.
    for (auto subpattern_id : llvm::reverse(subpattern_ids)) {
      AddWork({.pattern_id = subpattern_id,
               .work = PreWork{.scrutinee_id = SemIR::InstId::None},
               .allow_unmarked_ref = entry.allow_unmarked_ref});
    }
    return;
  }
  auto scrutinee = context_.insts().GetWithLocId(scrutinee_id);
  if (auto scrutinee_literal = scrutinee.inst.TryAs<SemIR::TupleLiteral>()) {
    auto subscrutinee_ids =
        context_.inst_blocks().Get(scrutinee_literal->elements_id);
    if (subscrutinee_ids.size() != subpattern_ids.size()) {
      CARBON_DIAGNOSTIC(TuplePatternSizeDoesntMatchLiteral, Error,
                        "tuple pattern expects {0} element{0:s}, but tuple "
                        "literal has {1}",
                        Diagnostics::IntAsSelect, Diagnostics::IntAsSelect);
      context_.emitter().Emit(entry.pattern_id,
                              TuplePatternSizeDoesntMatchLiteral,
                              subpattern_ids.size(), subscrutinee_ids.size());
      AddWorkAfterError(state, subpattern_ids, entry);
      return;
    }
    add_all_subscrutinees(subscrutinee_ids);
    return;
  }

  auto tuple_type_id = GetExpectedScrutineeTypeInSpecific(
      context_, entry.pattern_id, specific_id_stack_.back());
  auto converted_scrutinee_id = ConvertToValueOrRefOfType(
      context_, SemIR::LocId(entry.pattern_id), scrutinee_id, tuple_type_id);
  if (auto scrutinee_value = context_.insts().TryGetAs<SemIR::TupleValue>(
          converted_scrutinee_id)) {
    add_all_subscrutinees(
        context_.inst_blocks().Get(scrutinee_value->elements_id));
    return;
  }

  // A `let`'s tuple pattern of one pack expansion pattern,
  // `let (... each x: each T) = t;`, binds the pack to the elements of `t`, a
  // tuple of the one segment `⟬each T⟭`: its scrutinee is the pack whose
  // element at the pack index is `t`'s ("Tuple indexing",
  // docs/design/variadics.md, "Reduction rules"), so no element is copied.
  if (llvm::any_of(subpattern_ids, [&](SemIR::InstId subpattern_id) {
        return context_.insts().Is<SemIR::PackExpansionPattern>(subpattern_id);
      })) {
    auto loc_id = SemIR::LocId(entry.pattern_id);
    auto pack_type_id = GetExpectedScrutineeTypeInSpecific(
        context_, subpattern_ids.front(), specific_id_stack_.back());
    auto element_type_inst_ids =
        context_.inst_blocks().Get(context_.types()
                                       .GetAs<SemIR::TupleType>(tuple_type_id)
                                       .type_elements_id);
    if (subpattern_ids.size() != 1 || element_type_inst_ids.size() != 1 ||
        context_.types().GetTypeIdForTypeInstId(
            context_.types().GetAsTypeInstId(element_type_inst_ids.front())) !=
            pack_type_id) {
      context_.TODO(loc_id, "tuple pack segment matched with other segments");
      return;
    }
    auto scrutinee_value_id =
        ConvertToValueExpr(context_, converted_scrutinee_id);
    context_.inst_block_stack().Push();
    auto body_block_id = context_.inst_block_stack().PeekOrAdd();
    auto index_id = AddInst<SemIR::PackIndex>(
        context_, loc_id,
        {.type_id =
             GetSingletonType(context_, SemIR::IntLiteralType::TypeInstId)});
    auto element_id = AddInst<SemIR::PackElement>(
        context_, loc_id,
        {.type_id = GetPackElementType(
             context_, loc_id,
             context_.types().GetAs<SemIR::PackType>(pack_type_id)),
         .pack_id = scrutinee_value_id,
         .index_id = index_id});
    context_.inst_block_stack().Pop();
    add_all_subscrutinees(
        {AddInst<SemIR::PackExpansionExpr>(context_, loc_id,
                                           {.type_id = pack_type_id,
                                            .body_block_id = body_block_id,
                                            .result_id = element_id})});
    return;
  }

  auto tuple_type = context_.types().GetAs<SemIR::TupleType>(tuple_type_id);
  auto element_type_inst_ids =
      context_.inst_blocks().Get(tuple_type.type_elements_id);
  llvm::SmallVector<SemIR::InstId> subscrutinee_ids;
  subscrutinee_ids.reserve(element_type_inst_ids.size());
  for (auto [i, element_type_id] : llvm::enumerate(
           context_.types().GetBlockAsTypeIds(element_type_inst_ids))) {
    subscrutinee_ids.push_back(
        AddInst<SemIR::TupleAccess>(context_, scrutinee.loc_id,
                                    {.type_id = element_type_id,
                                     .tuple_id = converted_scrutinee_id,
                                     .index = SemIR::ElementIndex(i)}));
  }
  add_all_subscrutinees(subscrutinee_ids);
}

auto MatchContext::DoMatchCaseTuplePreWork(SemIR::TuplePattern tuple_pattern,
                                           SemIR::InstId scrutinee_id,
                                           WorkItem entry, bool is_test_pass)
    -> void {
  auto append_test_result = [&](SemIR::InstId result_id) {
    if (is_test_pass) {
      results_stack_.AppendToTop(result_id);
    }
  };
  if (tuple_pattern.type_id == SemIR::ErrorInst::TypeId) {
    append_test_result(SemIR::ErrorInst::InstId);
    return;
  }
  auto subpattern_ids = context_.inst_blocks().Get(tuple_pattern.elements_id);
  auto scrutinee = context_.insts().GetWithLocId(scrutinee_id);
  auto scrutinee_type_id =
      context_.types().GetUnqualifiedType(scrutinee.inst.type_id());
  if (scrutinee_type_id == SemIR::ErrorInst::TypeId) {
    append_test_result(SemIR::ErrorInst::InstId);
    return;
  }
  auto tuple_type =
      context_.types().TryGetAsIfValid<SemIR::TupleType>(scrutinee_type_id);
  if (!tuple_type) {
    // A nested tuple pattern against a non-tuple element (the root shape is
    // classified before the engine runs; see `EmitCaseArmTestAndBind` in
    // handle_match.cpp). A real pattern-type error in the design; for now it
    // stays behind the `case`-pattern TODO, like the same shape at the root.
    // BOTH passes diagnose — here and at the arity mismatch below — and never
    // both for one subtree: a failing shape the test pass reaches aborts
    // checking (the `None` fold result) or errors the arm's condition, and the
    // bind-dispatch guards (`EmitCaseArmTestAndBind`, handle_match.cpp) then
    // skip the bind pass for that arm, so the bind pass reaches a failing shape
    // only inside a subtree the test pass pruned as wholly irrefutable — which
    // would otherwise silently bind nothing. The bind-pass diagnostic is
    // located at the offending subpattern, not the arm's introducer: an
    // unguarded arm's case context is already popped when its bind pass runs,
    // and a guarded arm's — kept alive to carry the arm's else block — is never
    // read by the bind pass.
    if (is_test_pass) {
      context_.TODO(
          context_.match_case_stack().back().introducer_node_id,
          "match `case` pattern other than an integer literal, or a case "
          "guard");
      results_stack_.AppendToTop(SemIR::InstId::None);
    } else {
      context_.TODO(entry.pattern_id,
                    "match `case` pattern other than an integer literal, or "
                    "a case guard");
    }
    return;
  }
  auto element_type_inst_ids =
      context_.inst_blocks().Get(tuple_type->type_elements_id);
  if (subpattern_ids.size() != element_type_inst_ids.size()) {
    // Emitted by whichever pass reaches the mismatch; see the disjointness
    // argument above.
    CARBON_DIAGNOSTIC(MatchCaseTuplePatternWrongArity, Error,
                      "tuple pattern expects {0} element{0:s}, but match "
                      "scrutinee has {1}",
                      Diagnostics::IntAsSelect, Diagnostics::IntAsSelect);
    context_.emitter().Emit(entry.pattern_id, MatchCaseTuplePatternWrongArity,
                            subpattern_ids.size(),
                            element_type_inst_ids.size());
    append_test_result(SemIR::ErrorInst::InstId);
    return;
  }
  // Emit the element accesses eagerly, each with the SCRUTINEE's element
  // type; the pruned subtrees — irrefutable ones in the test pass, which
  // contribute no condition, and binding-free ones in the bind pass, whose
  // regions the test pass already spliced — get none.
  llvm::SmallVector<std::pair<SemIR::InstId, SemIR::InstId>> element_work;
  for (auto [i, subpattern_id] : llvm::enumerate(subpattern_ids)) {
    bool pruned = is_test_pass
                      ? IsIrrefutableMatchCasePattern(context_, subpattern_id)
                      : !MatchCasePatternHasBindings(context_, subpattern_id);
    if (pruned) {
      continue;
    }
    auto element_type_id =
        context_.types().GetTypeIdForTypeInstId(element_type_inst_ids[i]);
    auto subscrutinee_id =
        AddInst<SemIR::TupleAccess>(context_, scrutinee.loc_id,
                                    {.type_id = element_type_id,
                                     .tuple_id = scrutinee_id,
                                     .index = SemIR::ElementIndex(i)});
    element_work.push_back({subpattern_id, subscrutinee_id});
  }
  // Add the work in reverse so the elements process left to right.
  for (auto [subpattern_id, subscrutinee_id] : llvm::reverse(element_work)) {
    AddWork({.pattern_id = subpattern_id,
             .work = PreWork{.scrutinee_id = subscrutinee_id},
             .allow_unmarked_ref = entry.allow_unmarked_ref});
  }
}

auto MatchContext::DoMatchCaseStructPreWork(SemIR::StructPattern struct_pattern,
                                            SemIR::InstId scrutinee_id,
                                            WorkItem entry, bool is_test_pass)
    -> void {
  auto append_test_result = [&](SemIR::InstId result_id) {
    if (is_test_pass) {
      results_stack_.AppendToTop(result_id);
    }
  };
  if (struct_pattern.type_id == SemIR::ErrorInst::TypeId) {
    append_test_result(SemIR::ErrorInst::InstId);
    return;
  }
  auto subpattern_ids = context_.inst_blocks().Get(struct_pattern.elements_id);
  auto scrutinee = context_.insts().GetWithLocId(scrutinee_id);
  auto scrutinee_type_id =
      context_.types().GetUnqualifiedType(scrutinee.inst.type_id());
  if (scrutinee_type_id == SemIR::ErrorInst::TypeId) {
    append_test_result(SemIR::ErrorInst::InstId);
    return;
  }
  auto struct_type =
      context_.types().TryGetAsIfValid<SemIR::StructType>(scrutinee_type_id);
  if (!struct_type) {
    // A nested struct pattern against a non-struct element (the root shape
    // is classified before the engine runs; see `EmitCaseArmTestAndBind` in
    // handle_match.cpp). A real pattern-type error in the design; for now it
    // stays behind the `case`-pattern TODO, like the same shape at the root and
    // like the tuple twin above, with the same emission-disjointness argument
    // and the same per-pass locations: BOTH passes diagnose, never both for one
    // subtree, and the bind-pass diagnostic sits at the offending subpattern
    // because an unguarded arm's case context is popped before its bind pass
    // runs.
    if (is_test_pass) {
      context_.TODO(
          context_.match_case_stack().back().introducer_node_id,
          "match `case` pattern other than an integer literal, or a case "
          "guard");
      results_stack_.AppendToTop(SemIR::InstId::None);
    } else {
      context_.TODO(entry.pattern_id,
                    "match `case` pattern other than an integer literal, or "
                    "a case guard");
    }
    return;
  }

  // The pattern's field names ride its own type, index-aligned with its
  // elements; resolve each against the SCRUTINEE's field table, name-keyed
  // and order-free — each field-pattern matches "the same-named element"
  // (docs/design/pattern_matching.md, "Struct patterns"). These shape
  // checks run BEFORE the per-field prune loop, so a wholly irrefutable
  // pattern still gets them from whichever pass reaches the root, under
  // the same disjointness as the non-struct gate above.
  auto pattern_struct_type = context_.types().GetAs<SemIR::StructType>(
      ExtractExpectedScrutineeType(context_.sem_ir(), struct_pattern.type_id));
  auto pattern_fields =
      context_.struct_type_fields().Get(pattern_struct_type.fields_id);
  auto scrutinee_fields =
      context_.struct_type_fields().Get(struct_type->fields_id);
  Map<SemIR::NameId, int32_t> scrutinee_field_indices;
  for (auto [i, field] : llvm::enumerate(scrutinee_fields)) {
    scrutinee_field_indices.Insert(field.name_id, static_cast<int32_t>(i));
  }
  llvm::SmallVector<int32_t> element_scrutinee_indices;
  element_scrutinee_indices.reserve(pattern_fields.size());
  for (auto [field, subpattern_id] :
       llvm::zip_equal(pattern_fields, subpattern_ids)) {
    auto lookup = scrutinee_field_indices.Lookup(field.name_id);
    if (!lookup) {
      // "Every field name in the pattern must be a field name in the
      // scrutinee" (docs/design/pattern_matching.md, "Struct patterns").
      // Emitted by whichever pass reaches it; see the disjointness
      // argument above.
      CARBON_DIAGNOSTIC(MatchCaseStructPatternUnknownField, Error,
                        "struct pattern field `{0}` is not a field of the "
                        "match scrutinee's type {1}",
                        SemIR::NameId, SemIR::TypeId);
      context_.emitter().Emit(subpattern_id, MatchCaseStructPatternUnknownField,
                              field.name_id, scrutinee_type_id);
      append_test_result(SemIR::ErrorInst::InstId);
      return;
    }
    element_scrutinee_indices.push_back(lookup.value());
  }

  // Scrutinee fields the pattern leaves unmentioned are discarded only
  // under a trailing `_`; without one they are an error naming the missing
  // fields in scrutinee order — a struct's field set is finite and
  // nameable (docs/design/pattern_matching.md, "Struct patterns"). The
  // pattern's names are distinct (duplicates errored at inst build) and
  // each resolved to a scrutinee field above, so a size mismatch means
  // exactly that some scrutinee field is unmentioned.
  if (!struct_pattern.has_trailing_discard.ToBool() &&
      pattern_fields.size() != scrutinee_fields.size()) {
    RawStringOstream missing_stream;
    llvm::ListSeparator sep;
    int missing_count = 0;
    for (auto [i, field] : llvm::enumerate(scrutinee_fields)) {
      if (!llvm::is_contained(element_scrutinee_indices,
                              static_cast<int32_t>(i))) {
        missing_stream << sep << "`"
                       << context_.names().GetFormatted(field.name_id) << "`";
        ++missing_count;
      }
    }
    CARBON_DIAGNOSTIC(MatchCaseStructPatternMissingFields, Error,
                      "struct pattern has no trailing `_` and does not name "
                      "field{0:s} {1} of the match scrutinee's type {2}",
                      Diagnostics::IntAsSelect, std::string, SemIR::TypeId);
    context_.emitter().Emit(entry.pattern_id,
                            MatchCaseStructPatternMissingFields, missing_count,
                            missing_stream.TakeStr(), scrutinee_type_id);
    append_test_result(SemIR::ErrorInst::InstId);
    return;
  }

  // Emit the field accesses eagerly, in pattern (lexical) order, each with
  // the SCRUTINEE field's type and index; the pruned subtrees — irrefutable
  // ones in the test pass, which contribute no condition, and binding-free
  // ones in the bind pass, whose regions the test pass already spliced —
  // get no field access at all. Sub-match order is pattern order against
  // each field's named scrutinee element; the flat-`and` fold's recorded
  // observational-equivalence premise carries over unchanged, because
  // `StructAccess` on a supported scrutinee is total.
  llvm::SmallVector<std::pair<SemIR::InstId, SemIR::InstId>> field_work;
  for (auto [subpattern_id, scrutinee_index] :
       llvm::zip_equal(subpattern_ids, element_scrutinee_indices)) {
    bool pruned = is_test_pass
                      ? IsIrrefutableMatchCasePattern(context_, subpattern_id)
                      : !MatchCasePatternHasBindings(context_, subpattern_id);
    if (pruned) {
      continue;
    }
    auto field_type_id = context_.types().GetTypeIdForTypeInstId(
        scrutinee_fields[scrutinee_index].type_inst_id);
    auto subscrutinee_id = AddInst<SemIR::StructAccess>(
        context_, scrutinee.loc_id,
        {.type_id = field_type_id,
         .struct_id = scrutinee_id,
         .index = SemIR::ElementIndex(scrutinee_index)});
    field_work.push_back({subpattern_id, subscrutinee_id});
  }
  // Add the work in reverse so the fields process left to right.
  for (auto [subpattern_id, subscrutinee_id] : llvm::reverse(field_work)) {
    AddWork({.pattern_id = subpattern_id,
             .work = PreWork{.scrutinee_id = subscrutinee_id},
             .allow_unmarked_ref = entry.allow_unmarked_ref});
  }
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::TuplePattern /*tuple_pattern*/,
                              WorkItem entry) -> void {
  auto elements_id = context_.inst_blocks().Add(results_stack_.PeekArray());
  results_stack_.PopArray();
  // The elements are parameters, which can be values and references.
  SemIR::TupleLiteral literal = {
      .type_id = GetExpectedScrutineeTypeInSpecific(context_, entry.pattern_id,
                                                    specific_id_stack_.back()),
      .elements_id = elements_id};
  results_stack_.AppendToTop(
      AddInst(context_,
              SemIR::LocIdAndInst::RuntimeVerified(
                  context_.sem_ir(), SemIR::LocId(entry.pattern_id), literal)));
}

// Returns the elements of a tuple or struct literal, or `None` for any other
// expression.
static auto GetLiteralElements(Context& context, SemIR::InstId literal_id)
    -> SemIR::InstBlockId {
  auto literal = context.insts().Get(literal_id);
  if (auto tuple_literal = literal.TryAs<SemIR::TupleLiteral>()) {
    return tuple_literal->elements_id;
  }
  if (auto struct_literal = literal.TryAs<SemIR::StructLiteral>()) {
    return struct_literal->elements_id;
  }
  return SemIR::InstBlockId::None;
}

auto MatchContext::DoPreWork(State state, SemIR::StructPattern struct_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  // The `match` lanes walk the scrutinee's own struct type
  // (`DoMatchCaseStructPreWork`); the `let`/`var` lane below is upstream's.
  if (std::holds_alternative<MatchCaseState*>(state)) {
    DoMatchCaseStructPreWork(struct_pattern, scrutinee_id, entry,
                             /*is_test_pass=*/true);
    return;
  }
  if (auto** local_state = std::get_if<LocalState*>(&state);
      local_state && (*local_state)->in_match_case_bind) {
    DoMatchCaseStructPreWork(struct_pattern, scrutinee_id, entry,
                             /*is_test_pass=*/false);
    return;
  }
  auto subpattern_ids = context_.inst_blocks().Get(struct_pattern.elements_id);
  if (struct_pattern.type_id == SemIR::ErrorInst::TypeId) {
    AddWorkAfterError(state, subpattern_ids, entry);
    return;
  }
  if (need_subpattern_results()) {
    results_stack_.PushArray();
    AddAsPostWork(entry);
  }

  if (!scrutinee_id.has_value()) {
    CARBON_CHECK(std::holds_alternative<CalleeState*>(state) ||
                 std::holds_alternative<ThunkState*>(state));
    for (auto subpattern_id : llvm::reverse(subpattern_ids)) {
      AddWork({.pattern_id = subpattern_id,
               .work = PreWork{.scrutinee_id = SemIR::InstId::None},
               .allow_unmarked_ref = entry.allow_unmarked_ref});
    }
    return;
  }

  auto add_all_subscrutinees =
      [&](llvm::ArrayRef<SemIR::InstId> subscrutinee_ids) {
        for (auto [subpattern_id, subscrutinee_id] :
             llvm::reverse(llvm::zip_equal(subpattern_ids, subscrutinee_ids))) {
          AddWork({.pattern_id = subpattern_id,
                   .work = PreWork{.scrutinee_id = subscrutinee_id},
                   .allow_unmarked_ref = entry.allow_unmarked_ref});
        }
      };
  if (auto** caller_state = std::get_if<CallerState*>(&state);
      caller_state && (*caller_state)->forward_var_args) {
    // The thunk formed the literal from this pattern, and the conversion below
    // would make values of the elements.
    add_all_subscrutinees(context_.inst_blocks().Get(
        GetLiteralElements(context_, scrutinee_id)));
    return;
  }

  // TODO: Handle `_` fields in the pattern struct. If the final field is `_`,
  // then number of fields in the expected type will be less than, or equal to,
  // the number of fields in the scrutinee. Unmatched fields in the scrutinee
  // should be discarded.
  auto expected_type_id = GetExpectedScrutineeTypeInSpecific(
      context_, entry.pattern_id, specific_id_stack_.back());

  // TODO: This conversion is required to convert a StructLiteral into a
  // StructValue, because a StructLiteral scrutinee will produce a
  // StructAccess inst with a `Mixed` expression category, which can fail when
  // performing type conversions on fields (E.g., let {.a = b: i32} = {.a = 1}
  // needs to convert the IntLiteral `1` to an i32). If we can compute the
  // category of a StructAccess, where the struct being accessed as a `Mixed`
  // category, then we should be able to remove this conversion.
  scrutinee_id = ConvertToValueOrRefOfType(
      context_, SemIR::LocId(entry.pattern_id), scrutinee_id, expected_type_id);

  if (scrutinee_id == SemIR::ErrorInst::InstId) {
    AddWorkAfterError(state, subpattern_ids, entry);
    return;
  }

  auto scrutinee = context_.insts().GetWithLocId(scrutinee_id);

  auto pattern_struct_type_inst =
      context_.types().GetAs<SemIR::StructType>(expected_type_id);

  auto pattern_struct_fields =
      context_.struct_type_fields().Get(pattern_struct_type_inst.fields_id);

  auto scrutinee_struct_type_inst = context_.insts().GetAs<SemIR::StructType>(
      context_.types().GetTypeInstId(scrutinee.inst.type_id()));

  auto scrutinee_struct_fields =
      context_.struct_type_fields().Get(scrutinee_struct_type_inst.fields_id);

  llvm::SmallVector<SemIR::InstId> field_access_insts;
  field_access_insts.reserve(subpattern_ids.size());

  // TODO: This loop is O(m*n) for the number of fields in the
  // pattern/scrutinee. The nested looping should be removed once struct field
  // lookup is improved (see related TODO in PerformActionHelper in
  // member_access.cpp)
  for (auto field : pattern_struct_fields) {
    for (auto [i, s_field] : llvm::enumerate(scrutinee_struct_fields)) {
      if (field.name_id == s_field.name_id) {
        field_access_insts.push_back(GetOrAddInst<SemIR::StructAccess>(
            context_, scrutinee.loc_id,
            {.type_id =
                 context_.types().GetTypeIdForTypeInstId(s_field.type_inst_id),
             .struct_id = scrutinee_id,
             .index = SemIR::ElementIndex(i)}));
        break;
      }
    }
  }
  add_all_subscrutinees(field_access_insts);
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::StructPattern /*struct_pattern*/,
                              WorkItem entry) -> void {
  auto elements_id = context_.inst_blocks().Add(results_stack_.PeekArray());
  results_stack_.PopArray();
  // The elements are parameters, which can be values and references.
  SemIR::StructLiteral literal = {
      .type_id = GetExpectedScrutineeTypeInSpecific(context_, entry.pattern_id,
                                                    specific_id_stack_.back()),
      .elements_id = elements_id};
  results_stack_.AppendToTop(
      AddInst(context_,
              SemIR::LocIdAndInst::RuntimeVerified(
                  context_.sem_ir(), SemIR::LocId(entry.pattern_id), literal)));
}

// TODO: There is a cycle through pattern matching with an action.
// NOLINTNEXTLINE(misc-no-recursion)
auto MatchContext::DoPreWork(State state, SemIR::SpliceInst /*splice*/,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  auto specific_pattern_const_id = SemIR::GetConstantValueInSpecific(
      context_.sem_ir(), specific_id_stack_.back(), entry.pattern_id);
  auto specific_pattern_id =
      context_.constant_values().GetInstId(specific_pattern_const_id);
  CARBON_KIND_SWITCH(state) {
    case CARBON_KIND(CallerState* caller_state): {
      // TODO: find a way to defer adding the bundle until we know we're
      // adding the action.
      auto args_id = context_.bundles()
                         .AddCanonical<SemIR::CallerPatternMatchAction::Args>(
                             {.pattern_id = specific_pattern_id,
                              .arg_id = scrutinee_id,
                              .callee_specific_id = specific_id_stack_.back()});
      caller_state->call_args.push_back(
          HandleAction<SemIR::CallerPatternMatchAction>(
              context_, SemIR::LocId(entry.pattern_id),
              context_.types().GetTypeInstId(GetExpectedScrutineeTypeInSpecific(
                  context_, entry.pattern_id, specific_id_stack_.back())),
              {.type_id = SemIR::InstType::TypeId, .args_id = args_id}));
      break;
    }
    case CARBON_KIND(ThunkState* _): {
      CARBON_FATAL("TODO: support thunk matching of pattern splices");
    }
    case CARBON_KIND(LocalState* _): {
      CARBON_FATAL("TODO: support local matching of pattern splices");
    }
    case CARBON_KIND(MatchCaseState* _): {
      CARBON_FATAL("TODO: support match case matching of pattern splices");
    }
    case CARBON_KIND(CalleeState* callee_state): {
      CARBON_CHECK(!scrutinee_id.has_value());
      auto result_id = HandleAction<SemIR::CalleePatternMatchAction>(
          context_, SemIR::LocId(entry.pattern_id),
          context_.types().GetTypeInstId(GetExpectedScrutineeTypeInSpecific(
              context_, entry.pattern_id, specific_id_stack_.back())),
          {.type_id = SemIR::InstType::TypeId,
           .args_id =
               context_.bundles()
                   .AddCanonical<SemIR::CalleePatternMatchAction::Args>(
                       {.pattern_id = specific_pattern_id,
                        .parent_index = callee_state->index.Allocate()})});
      callee_state->PushCallParamPattern(
          context_, SemIR::LocId(entry.pattern_id), entry.pattern_id,
          specific_id_stack_.back());
      callee_state->call_params.push_back(result_id);
      results_stack_.AppendToTop(result_id);
    }
  }
}

auto MatchContext::DoPreWork(State state,
                             SemIR::AnyReturnPattern return_pattern,
                             SemIR::InstId /*scrutinee_id*/, WorkItem entry)
    -> void {
  CARBON_CHECK(std::holds_alternative<CalleeState*>(state));
  if (need_subpattern_results()) {
    auto type_id = GetExpectedScrutineeTypeInSpecific(
        context_, entry.pattern_id, specific_id_stack_.back());
    SemIR::InstKind result_kind =
        return_pattern.kind == SemIR::RefReturnPattern::Kind
            ? SemIR::RefReturn::Kind
            : SemIR::ValueReturn::Kind;
    results_stack_.AppendToTop(AddInst(
        context_,
        SemIR::LocIdAndInst::RuntimeVerified(
            context_.sem_ir(), SemIR::LocId(entry.pattern_id),
            SemIR::AnyReturnPattern{.kind = result_kind, .type_id = type_id})));
  }
}

auto MatchContext::DoIndirectPreWorkImpl(State state, WorkItem entry) -> void {
  CARBON_CHECK(!std::holds_alternative<CalleeState*>(state));
  AddAsPostWork(entry);
  auto constant_id = SemIR::GetConstantValueInSpecific(
      context_.sem_ir(), specific_id_stack_.back(), entry.pattern_id);
  entry.pattern_id = context_.constant_values().GetInstId(constant_id);
  // Now that we've substituted the current specific into the underlying
  // pattern, we shouldn't try to redundantly reapply that specific while
  // matching it.
  specific_id_stack_.push_back(SemIR::SpecificId::None);
  AddWork(entry);
}

auto MatchContext::DoPreWork(State state,
                             SemIR::SpecificConstant specific_constant,
                             SemIR::InstId /*scrutinee_id*/, WorkItem entry)
    -> void {
  if (std::holds_alternative<CalleeState*>(state)) {
    // In callee pattern matching, we need to produce call parameter patterns
    // with the SpecificConstant's specific substituted into them, so we need
    // to defer substitution until that point. Instead, we treat that specific
    // as the current specific while traversing the underlying inst.
    AddAsPostWork(entry);
    LoadImportRef(context_, specific_constant.inst_id);
    entry.pattern_id = specific_constant.inst_id;
    specific_id_stack_.push_back(specific_constant.specific_id);
    AddWork(entry);
  } else {
    DoIndirectPreWorkImpl(state, entry);
  }
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::SpecificConstant /*specific_constant*/,
                              WorkItem /*entry*/) -> void {
  specific_id_stack_.pop_back();
}

auto MatchContext::DoPreWork(State state, SemIR::ImportRefLoaded /*import_ref*/,
                             SemIR::InstId /*scrutinee_id*/, WorkItem entry)
    -> void {
  DoIndirectPreWorkImpl(state, entry);
}

auto MatchContext::DoPostWork(State /*state*/,
                              SemIR::ImportRefLoaded /*import_ref*/,
                              WorkItem /*entry*/) -> void {
  specific_id_stack_.pop_back();
}

auto MatchContext::DoPreWork(State state,
                             SemIR::DefaultValuePattern default_value_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  CARBON_KIND_SWITCH(state) {
    case CARBON_KIND(CallerState* _): {
      // If there's no scrutinee supplied, supply the default value instead.
      if (!scrutinee_id.has_value()) {
        auto [inst_id, _] = WrapInstForSpecific(
            context_, SemIR::LocId(default_value_pattern.value_id),
            default_value_pattern.value_id, specific_id_stack_.back());
        scrutinee_id = inst_id;
      }
      break;
    }
    case CARBON_KIND(CalleeState* _): {
      /* no-op */
      break;
    }
    default: {
      break;
    }
  }

  // Process the subpattern for the default.
  AddWork({.pattern_id = default_value_pattern.subpattern_id,
           .work = PreWork{.scrutinee_id = scrutinee_id},
           .allow_unmarked_ref = entry.allow_unmarked_ref});
}

// A pack expansion pattern matches the run of arguments that the call grouped
// into its scrutinee by matching its operand, the each-name binding, against it
// (docs/design/variadics.md, "Pattern matching"); the operand's parameter
// converts the run to the value of the pack. The pack's arity is a deduced
// parameter ("Explicit deduced arities"), so the callee binds it like an
// implicit parameter, before the pack itself.
auto MatchContext::DoPreWork(State state,
                             SemIR::PackExpansionPattern pack_pattern,
                             SemIR::InstId scrutinee_id, WorkItem entry)
    -> void {
  AddWork({.pattern_id = pack_pattern.subpattern_id,
           .work = PreWork{.scrutinee_id = scrutinee_id},
           .allow_unmarked_ref = entry.allow_unmarked_ref});
  // A pack whose type is an each-name has no arity of its own.
  if (std::holds_alternative<CalleeState*>(state) &&
      pack_pattern.arity_pattern_id.has_value()) {
    AddWork({.pattern_id = pack_pattern.arity_pattern_id,
             .work = PreWork{.scrutinee_id = SemIR::InstId::None}});
  }
}

// TODO: There is a cycle through pattern matching with an action.
// NOLINTNEXTLINE(misc-no-recursion)
auto MatchContext::Dispatch(State state, WorkItem entry) -> void {
  if (entry.pattern_id == SemIR::ErrorInst::InstId) {
    if (need_subpattern_results()) {
      results_stack_.AppendToTop(SemIR::ErrorInst::InstId);
    }
    return;
  }
  auto pattern = context_.insts().Get(entry.pattern_id);
  CARBON_KIND_SWITCH(entry.work) {
    case CARBON_KIND(PreWork work): {
      // TODO: Require that `work.scrutinee_id` is valid if and only if insts
      // should be emitted, once we start emitting `Param` insts in the
      // `ParamPattern` case.
      CARBON_KIND_SWITCH(pattern) {
        case CARBON_KIND_ANY(SemIR::AnyBindingPattern, any_binding_pattern): {
          DoPreWork(state, any_binding_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND_ANY(SemIR::AnyParamPattern, any_param_pattern): {
          DoPreWork(state, any_param_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND_ANY(SemIR::AnyReturnPattern, return_pattern): {
          DoPreWork(state, return_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::ExprPattern expr_pattern): {
          DoPreWork(state, expr_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::FieldDecl field_decl): {
          DoPreWork(state, field_decl, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::ReturnSlotPattern return_slot_pattern): {
          DoPreWork(state, return_slot_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::VarPattern var_pattern): {
          DoPreWork(state, var_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::TuplePattern tuple_pattern): {
          DoPreWork(state, tuple_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::StructPattern struct_pattern): {
          // No PostWork case is registered: none is ever scheduled — the
          // match walks never need a struct RESULT value, the same reason
          // the tuple match lane never schedules its PostWork.
          DoPreWork(state, struct_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::SpliceInst splice_inst): {
          DoPreWork(state, splice_inst, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::SpecificConstant specific_constant): {
          DoPreWork(state, specific_constant, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::ImportRefLoaded import_ref): {
          DoPreWork(state, import_ref, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::DefaultValuePattern default_value_pattern): {
          DoPreWork(state, default_value_pattern, work.scrutinee_id, entry);
          break;
        }
        case CARBON_KIND(SemIR::PackExpansionPattern pack_pattern): {
          DoPreWork(state, pack_pattern, work.scrutinee_id, entry);
          break;
        }
        default: {
          CARBON_FATAL("Inst kind not handled: {0}", pattern.kind());
        }
      }
      break;
    }
    case CARBON_KIND(PostWork _): {
      CARBON_KIND_SWITCH(pattern) {
        case CARBON_KIND_ANY(SemIR::AnyBindingPattern, any_binding_pattern): {
          DoPostWork(state, any_binding_pattern, entry);
          break;
        }
        case CARBON_KIND_ANY(SemIR::AnyParamPattern, any_param_pattern): {
          DoPostWork(state, any_param_pattern, entry);
          break;
        }
        case CARBON_KIND(SemIR::ExprPattern expr_pattern): {
          DoPostWork(state, expr_pattern, entry);
          break;
        }
        case CARBON_KIND(SemIR::ReturnSlotPattern return_slot_pattern): {
          DoPostWork(state, return_slot_pattern, entry);
          break;
        }
        case CARBON_KIND(SemIR::VarPattern var_pattern): {
          DoPostWork(state, var_pattern, entry);
          break;
        }
        case CARBON_KIND(SemIR::TuplePattern tuple_pattern): {
          DoPostWork(state, tuple_pattern, entry);
          break;
        }
        case CARBON_KIND(SemIR::StructPattern struct_pattern): {
          DoPostWork(state, struct_pattern, entry);
          break;
        }
        case CARBON_KIND(SemIR::SpecificConstant specific_constant): {
          DoPostWork(state, specific_constant, entry);
          break;
        }
        case CARBON_KIND(SemIR::ImportRefLoaded import_ref): {
          DoPostWork(state, import_ref, entry);
          break;
        }
        default: {
          CARBON_FATAL("Inst kind not handled: {0}", pattern.kind());
        }
      }
      break;
    }
  }
}

auto CalleePatternMatch(Context& context, SemIR::LocId loc_id,
                        SemIR::InstBlockId implicit_param_patterns_id,
                        SemIR::InstBlockId param_patterns_id,
                        SemIR::InstId return_pattern_id)
    -> CalleePatternMatchResults {
  if (!return_pattern_id.has_value() && !param_patterns_id.has_value() &&
      !implicit_param_patterns_id.has_value()) {
    return {.call_param_patterns_id = SemIR::InstBlockId::None,
            .call_params_id = SemIR::InstBlockId::None,
            .param_ranges = SemIR::Function::CallParamIndexRanges::Empty};
  }

  CalleeState state = {.index = IndexSource(SemIR::CallParamIndex(0))};
  MatchContext match(context, loc_id);

  // We add work to the stack in reverse so that the results will be produced
  // in the original order.
  if (implicit_param_patterns_id.has_value()) {
    for (SemIR::InstId inst_id :
         context.inst_blocks().Get(implicit_param_patterns_id)) {
      match.Match(
          &state,
          {.pattern_id = inst_id,
           .work = MatchContext::PreWork{.scrutinee_id = SemIR::InstId::None}});
    }
  }
  auto implicit_end = SemIR::CallParamIndex(state.call_params.size());

  if (param_patterns_id.has_value()) {
    for (SemIR::InstId inst_id : context.inst_blocks().Get(param_patterns_id)) {
      match.Match(
          &state,
          {.pattern_id = inst_id,
           .work = MatchContext::PreWork{.scrutinee_id = SemIR::InstId::None}});
    }
  }
  auto explicit_end = SemIR::CallParamIndex(state.call_params.size());

  if (return_pattern_id.has_value()) {
    match.Match(
        &state,
        {.pattern_id = return_pattern_id,
         .work = MatchContext::PreWork{.scrutinee_id = SemIR::InstId::None}});
  }
  auto return_end = SemIR::CallParamIndex(state.call_params.size());
  CARBON_CHECK(state.call_params.size() == state.call_param_patterns.size());

  return {.call_param_patterns_id =
              context.inst_blocks().Add(state.call_param_patterns),
          .call_params_id = context.inst_blocks().Add(state.call_params),
          .param_ranges = {implicit_end, explicit_end, return_end}};
}

auto CalleeReturnPatternMatch(Context& context, SemIR::LocId loc_id,
                              const CalleePatternMatchResults& param_results,
                              SemIR::InstId return_pattern_id)
    -> CalleePatternMatchResults {
  CARBON_CHECK(param_results.param_ranges.return_size() == 0);
  auto call_param_patterns =
      context.inst_blocks().GetOrEmpty(param_results.call_param_patterns_id);
  auto call_params =
      context.inst_blocks().GetOrEmpty(param_results.call_params_id);
  CARBON_CHECK(call_params.size() == call_param_patterns.size());
  auto explicit_end = param_results.param_ranges.explicit_end();
  CARBON_CHECK(static_cast<size_t>(explicit_end.index) == call_params.size());

  CalleeState state = {
      .index = IndexSource(explicit_end),
      .call_params = llvm::SmallVector<SemIR::InstId>(call_params.begin(),
                                                      call_params.end()),
      .call_param_patterns = llvm::SmallVector<SemIR::InstId>(
          call_param_patterns.begin(), call_param_patterns.end())};
  MatchContext match(context, loc_id);
  match.Match(&state, {.pattern_id = return_pattern_id,
                       .work = MatchContext::PreWork{.scrutinee_id =
                                                         SemIR::InstId::None}});
  auto return_end = SemIR::CallParamIndex(state.call_params.size());
  CARBON_CHECK(state.call_params.size() == state.call_param_patterns.size());

  return {.call_param_patterns_id =
              context.inst_blocks().Add(state.call_param_patterns),
          .call_params_id = context.inst_blocks().Add(state.call_params),
          .param_ranges = {param_results.param_ranges.implicit_end(),
                           explicit_end, return_end}};
}

auto ThunkPatternMatch(Context& context, SemIR::LocId loc_id,
                       llvm::ArrayRef<SemIR::InstId> param_pattern_ids,
                       llvm::ArrayRef<SemIR::InstId> outer_call_args)
    -> ThunkPatternMatchResults {
  ThunkState state = {.outer_call_args = outer_call_args};
  MatchContext match(context, loc_id);

  llvm::SmallVector<SemIR::InstId> inner_args;
  inner_args.reserve(outer_call_args.size());

  for (SemIR::InstId inst_id : param_pattern_ids) {
    inner_args.push_back(match.MatchWithResult(
        &state,
        {.pattern_id = inst_id,
         .work = MatchContext::PreWork{.scrutinee_id = SemIR::InstId::None},
         .allow_unmarked_ref = true}));
  }

  return {.syntactic_args = std::move(inner_args),
          .ignored_call_args = state.outer_call_args};
}

// TODO: There is a cycle through pattern matching with an action.
// NOLINTNEXTLINE(misc-no-recursion)
auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::CallerPatternMatchAction action) -> SemIR::InstId {
  auto args = context.bundles().Get(action.args_id);
  CallerState state;
  MatchContext match(context, loc_id, args.callee_specific_id);

  match.Match(&state,
              {.pattern_id = args.pattern_id,
               .work = MatchContext::PreWork{.scrutinee_id = args.arg_id},
               .allow_unmarked_ref = false});

  CARBON_CHECK(state.call_args.size() == 1,
               "TODO: add support for composite forms");
  return state.call_args[0];
}

// TODO: There is a cycle through pattern matching with an action.
// NOLINTNEXTLINE(misc-no-recursion)
auto PerformAction(Context& context, SemIR::LocId loc_id,
                   SemIR::CalleePatternMatchAction action) -> SemIR::InstId {
  auto args = context.bundles().Get(action.args_id);
  CalleeState state = {.index = IndexSource(args.parent_index)};
  MatchContext match(context, loc_id);

  auto result_id = match.MatchWithResult(
      &state,
      {.pattern_id = args.pattern_id,
       .work = MatchContext::PreWork{.scrutinee_id = SemIR::InstId::None},
       .allow_unmarked_ref = true});
  CARBON_CHECK(state.index.Peek().index <= args.parent_index.index + 1,
               "TODO: add support for composite forms");
  return result_id;
}

// Returns the elements of a tuple or struct pattern, or `None` for any other
// pattern.
static auto GetPatternElements(Context& context, SemIR::InstId pattern_id)
    -> SemIR::InstBlockId {
  auto const_id = context.constant_values().GetConstantInstId(pattern_id);
  if (!const_id.has_value()) {
    return SemIR::InstBlockId::None;
  }
  auto pattern = context.insts().Get(const_id);
  if (auto tuple_pattern = pattern.TryAs<SemIR::TuplePattern>()) {
    return tuple_pattern->elements_id;
  }
  if (auto struct_pattern = pattern.TryAs<SemIR::StructPattern>()) {
    return struct_pattern->elements_id;
  }
  return SemIR::InstBlockId::None;
}

// An override with the same signature except for the type of `self` can be
// used directly. We emit a thunk to adjust `self`, but the caller has already
// initialized the `var` arguments. Initializing them again would run extra
// copies and reject initializers of non-copyable types.
static auto CanForwardOverrideVarArgs(Context& context,
                                      SemIR::SpecificId specific_id,
                                      SemIR::InstBlockId param_patterns_id,
                                      SemIR::InstId self_arg_id,
                                      llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> bool {
  if (!self_arg_id.has_value() || arg_ids.empty() ||
      !context.scope_stack().IsInFunctionScope()) {
    return false;
  }
  const auto& caller = GetCurrentFunctionForReturn(context);
  auto thunk_id = caller.thunk_id();
  if (!thunk_id.has_value()) {
    return false;
  }
  const auto& sem_ir = context.sem_ir();
  const auto& thunk = sem_ir.thunks().Get(thunk_id);
  if (!thunk.override_self_type_id.has_value()) {
    return false;
  }

  // The Carbon calling convention gives the thunk private storage. A C++
  // vtable entry can instead receive an rvalue reference to a caller's object.
  auto class_id = context.types()
                      .GetAs<SemIR::ClassType>(thunk.override_self_type_id)
                      .class_id;
  auto vtable = context.insts().TryGetAsIfValid<SemIR::VtableDecl>(
      context.classes().Get(class_id).vtable_decl_id);
  if (!vtable ||
      !context.vtables().Get(vtable->vtable_id).carbon_native_vtable) {
    return false;
  }

  // Only forward the call to the override itself, with the thunk's original
  // parameters, one runtime argument per explicit pattern.
  auto params = context.inst_blocks().Get(caller.call_params_id);
  auto outer = context.inst_blocks().GetOrEmpty(caller.param_patterns_id);
  if (outer.size() != arg_ids.size() + 1 ||
      caller.call_param_ranges.implicit_size() != 0) {
    return false;
  }
  const auto& callee = context.functions().Get(
      SemIR::GetCalleeAsFunction(sem_ir, thunk.callee_id).function_id);
  auto inner = context.inst_blocks().GetOrEmpty(callee.param_patterns_id);
  if (callee.param_patterns_id != param_patterns_id ||
      inner.size() != outer.size() ||
      callee.call_param_ranges.implicit_size() != 0 ||
      callee.call_param_ranges.explicit_size() !=
          caller.call_param_ranges.explicit_size() ||
      caller.GetDeclaredReturnForm(sem_ir) !=
          callee.GetDeclaredReturnForm(sem_ir, specific_id)) {
    return false;
  }

  // A `var self` would require initializing a derived object. For every
  // other `var`, the thunk must already own storage of the required type. A
  // tuple or struct pattern has a runtime argument for each of its elements,
  // and its argument is a literal of them.
  struct Param {
    SemIR::InstId outer_id;
    SemIR::InstId inner_id;
    SemIR::InstId arg_id;
  };
  llvm::SmallVector<Param> worklist;
  auto add_params = [&](llvm::ArrayRef<SemIR::InstId> outer_ids,
                        llvm::ArrayRef<SemIR::InstId> inner_ids,
                        llvm::ArrayRef<SemIR::InstId> arg_ids) {
    for (auto [outer_id, inner_id, arg_id] :
         llvm::reverse(llvm::zip_equal(outer_ids, inner_ids, arg_ids))) {
      worklist.push_back(
          {.outer_id = outer_id, .inner_id = inner_id, .arg_id = arg_id});
    }
  };
  add_params(outer.drop_front(), inner.drop_front(), arg_ids);
  worklist.push_back({.outer_id = outer.front(),
                      .inner_id = inner.front(),
                      .arg_id = self_arg_id});
  auto num_params = caller.call_param_ranges.explicit_size();
  int index = 0;
  while (!worklist.empty()) {
    auto param = worklist.pop_back_val();
    if (context.insts().Get(param.arg_id).type_id() !=
        GetExpectedScrutineeTypeInSpecific(context, param.inner_id,
                                           specific_id)) {
      return false;
    }
    auto outer_elements_id = GetPatternElements(context, param.outer_id);
    auto inner_elements_id = GetPatternElements(context, param.inner_id);
    if (outer_elements_id.has_value() && inner_elements_id.has_value()) {
      auto arg_elements_id = GetLiteralElements(context, param.arg_id);
      auto outer_elements = context.inst_blocks().Get(outer_elements_id);
      auto inner_elements = context.inst_blocks().Get(inner_elements_id);
      auto arg_elements = context.inst_blocks().GetOrEmpty(arg_elements_id);
      if (outer_elements.size() != arg_elements.size() ||
          inner_elements.size() != arg_elements.size()) {
        return false;
      }
      add_params(outer_elements, inner_elements, arg_elements);
      continue;
    }
    auto kind = GetFullParamPatternKind(context, param.outer_id);
    if (!kind || (index == 0 && *kind == ParamPatternKind::Var) ||
        kind != GetFullParamPatternKind(context, param.inner_id) ||
        index == num_params ||
        (index != 0 && param.arg_id != params[index])) {
      return false;
    }
    ++index;
  }
  return index == num_params;
}

auto CallerPatternMatch(
    Context& context, SemIR::LocId loc_id, SemIR::SpecificId specific_id,
    SemIR::InstId self_pattern_id, SemIR::InstBlockId param_patterns_id,
    SemIR::InstId return_pattern_id, SemIR::InstId self_arg_id,
    llvm::ArrayRef<SemIR::InstId> arg_refs, SemIR::InstId return_arg_id,
    bool is_desugared, const SemIR::ClangDecl* cpp_callee)
    -> SemIR::InstBlockId {
  CallerState state = {
      .cpp_callee = cpp_callee,
      .forward_var_args =
          is_desugared &&
          CanForwardOverrideVarArgs(context, specific_id, param_patterns_id,
                                    self_arg_id, arg_refs)};
  MatchContext match(context, loc_id, specific_id);

  // When we have a separate `self_arg_id`, we concatenate that onto the front
  // of the arg_refs to match against the first parameter.
  llvm::ArrayRef<SemIR::InstId> self_arg_refs = {};
  if (self_arg_id.has_value()) {
    self_arg_refs = self_arg_id;
    CARBON_CHECK(self_pattern_id.has_value());
  }

  // `arg_refs` may have a smaller arity than `param_patterns_id` due to the
  // possible presence of default values for some parameters. We use
  // `zip_longest` here to allow for that size disparity. But we presume we
  // always have a parameter pattern, so test that presumption here.
  CARBON_CHECK(self_arg_refs.size() + arg_refs.size() <=
               context.inst_blocks().GetOrEmpty(param_patterns_id).size());
  for (const auto& [maybe_arg_id, maybe_param_pattern_id] : llvm::zip_longest(
           llvm::concat<const SemIR::InstId>(self_arg_refs, arg_refs),
           context.inst_blocks().GetOrEmpty(param_patterns_id))) {
    CARBON_CHECK(maybe_param_pattern_id.has_value());
    const auto& param_pattern_id = *maybe_param_pattern_id;
    const auto& arg_id =
        maybe_arg_id.has_value() ? *maybe_arg_id : SemIR::InstId::None;
    match.Match(&state,
                {.pattern_id = param_pattern_id,
                 .work = MatchContext::PreWork{.scrutinee_id = arg_id},
                 .allow_unmarked_ref = arg_id == self_arg_id || is_desugared});
  }

  // Track the return storage, if present.
  if (return_pattern_id.has_value()) {
    // TODO: Do the match even if return_arg_id is None, so that subsequent
    // args are at the right index in the arg block.
    if (return_arg_id.has_value()) {
      match.Match(&state, {.pattern_id = return_pattern_id,
                           .work = MatchContext::PreWork{.scrutinee_id =
                                                             return_arg_id}});
    }
  } else {
    CARBON_CHECK(!return_arg_id.has_value(), "No pattern to match return arg");
  }

  return context.inst_blocks().Add(state.call_args);
}

auto LocalPatternMatch(Context& context, SemIR::LocId loc_id,
                       SemIR::InstId pattern_id, SemIR::InstId scrutinee_id)
    -> void {
  bool use_global_init = UseGlobalInit(context);
  if (use_global_init) {
    context.global_init().Resume();
  }
  LocalState state = {.in_global_init = use_global_init};
  MatchContext match(context, loc_id);
  match.Match(&state,
              {.pattern_id = pattern_id,
               .work = MatchContext::PreWork{.scrutinee_id = scrutinee_id}});
  if (use_global_init) {
    context.global_init().Suspend();
  }
}

auto MatchCasePatternMatch(Context& context, SemIR::InstId pattern_id,
                           SemIR::InstId scrutinee_id,
                           Parse::NodeId case_node_id) -> SemIR::InstId {
  MatchCaseState state = {.case_node_id = case_node_id,
                          .root_pattern_id = pattern_id};
  MatchContext match(context, SemIR::LocId(pattern_id));
  auto cond_ids = match.MatchWithConditions(
      &state, {.pattern_id = pattern_id,
               .work = MatchContext::PreWork{.scrutinee_id = scrutinee_id}});
  return FoldMatchCaseConditions(context, case_node_id, cond_ids);
}

auto MatchCaseBindPatternMatch(Context& context, SemIR::InstId pattern_id,
                               SemIR::InstId scrutinee_id) -> void {
  LocalState state = {.in_match_case_bind = true};
  MatchContext match(context, SemIR::LocId(pattern_id));
  match.Match(&state,
              {.pattern_id = pattern_id,
               .work = MatchContext::PreWork{.scrutinee_id = scrutinee_id}});
}

}  // namespace Carbon::Check
