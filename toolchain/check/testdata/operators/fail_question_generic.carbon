// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/fail_question_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/fail_question_generic.carbon

// The B2a probes bounding the W-071 discharge (fork/b2/plan.md §2.2-2.3,
// §3): the uniformity pin for symbolic-typed operand TEMPORARIES (risks
// R-2/R-3 — the widening must not leak past choice specifics, and the
// `MakeR()?` shape must diagnose cleanly, not crash), and the SF-6 negative
// probe for a rejected instantiation of the widened symbolic-choice `var`
// shape (risk R-8 — diagnostic, not crash, at monomorphization).

// --- fail_symbolic_temporary_uniformity.carbon
library "[[@TEST_NAME]]";

// The §2.3 uniformity pin, side by side: an operand that is itself a
// TEMPORARY of a bare symbolic-binding type (`MakeR(R)?`) diagnoses exactly
// what a `var` of the same type diagnoses — the ordinary missing
// `Core.Destroy` for a symbolic non-choice type (a language-wide bound
// question upstream answers with interface bounds, per
// generic/fail_generic_copy.carbon's `T: Core.Destroy`). `?` gets no
// carve-out in either direction: if `VarSide` starts compiling, the §2.2
// clause is keyed too wide (R-2's falsifier); if `QuestionSide` crashes or
// compiles silently, the uniformity policy is falsified (R-3) and §2.3's
// pre-declared narrowed-gate fallback applies instead.

// Declaration-only maker (the abstract.carbon `ReturnAbstract` precedent):
// returns a value of the caller's facet binding.
// Diverging maker (the Diverge shape): a GENERIC function must be defined
// to be callable, and no R2 value is conjurable, so it diverges — the
// probes below never run, they only need to CHECK.
fn MakeR(generic R2: Core.Try where .BreakType = i32) -> R2 {
  return MakeR(R2);
}

fn QuestionSide[R: Core.Try where .BreakType = i32](e: i32) -> R {
  // The operand temporary's destroy is attempted once per exclusive
  // discharge path: the break path's whole-function discharge and the
  // statement-end temporary discharge. The CARRIER temporary's destroy
  // resolves (a symbolic choice specific, §2.2); only the operand fails.
  // CHECK:STDERR:        ╭─┤ fail_symbolic_temporary_uniformity.carbon:[[@LINE+32]]:34
  // CHECK:STDERR: ->     │   let unused c: R.ContinueType = MakeR(R)?;
  // CHECK:STDERR:        ·                                  ━━━━┳━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `R` that implements
  // CHECK:STDERR:        · ┃        `Core.Try where .(Core.Try.BreakType) = i32` into type implementing
  // CHECK:STDERR:        · ┃        `Core.Destroy`
  // CHECK:STDERR:        · ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        · ───────────────────┬───────────────────
  // CHECK:STDERR:        ·                    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                       │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_symbolic_temporary_uniformity.carbon:[[@LINE+16]]:34
  // CHECK:STDERR: ->     │   let unused c: R.ContinueType = MakeR(R)?;
  // CHECK:STDERR:        ·                                  ━━━━┳━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `R` that implements
  // CHECK:STDERR:        · ┃        `Core.Try where .(Core.Try.BreakType) = i32` into type implementing
  // CHECK:STDERR:        · ┃        `Core.Destroy`
  // CHECK:STDERR:        · ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        · ───────────────────┬───────────────────
  // CHECK:STDERR:        ·                    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                       │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused c: R.ContinueType = MakeR(R)?;
  return R.FromBreak(e);
}

fn VarSide[R: Core.Try where .BreakType = i32]() -> R {
  // The same missing destroy, one discharge path (the return): initializing
  // from the call is an in-place init, so the `var` storage is the only
  // registered cleanup (the eval/call.carbon fail_todo_dependent_call_type
  // location shape).
// to be callable, and no R2 value is conjurable, so it diverges — the
// probes below never run, they only need to CHECK.
fn MakeR(generic R2: Core.Try where .BreakType = i32) -> R2 {
  return MakeR(R2);
}
// to be callable, and no R2 value is conjurable, so it diverges — the
// probes below never run, they only need to CHECK.
// CHECK:STDERR:        ╭─┤ fail_symbolic_temporary_uniformity.carbon:[[@LINE+11]]:1
// CHECK:STDERR:        │ fn MakeR(generic R2: Core.Try where .BreakType = i32) -> R2 {
// CHECK:STDERR:        · ──────────────────────────────┬──────────────────────────────
// CHECK:STDERR:        ·                               ╰──┤ previously defined here [RedeclPrevDef]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn MakeR(generic R2: Core.Try where .BreakType = i32) -> R2 {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: redefinition of `fn MakeR`
// CHECK:STDERR:        ·                                  ┃        [RedeclRedef]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MakeR(generic R2: Core.Try where .BreakType = i32) -> R2 {
  return MakeR(R2);
}
  // CHECK:STDERR:        ╭─┤ fail_symbolic_temporary_uniformity.carbon:[[@LINE+15]]:3
  // CHECK:STDERR: ->     │   var unused x: R = MakeR(R);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `R` that implements
  // CHECK:STDERR:        ·      ┃        `Core.Try where .(Core.Try.BreakType) = i32` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        · ───────────────────┬───────────────────
  // CHECK:STDERR:        ·                    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                       │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: R = MakeR(R);
  return R.FromBreak(0);
}

// --- fail_sf6_rejected_instantiation.carbon
library "[[@TEST_NAME]]";

// The R-8 negative probe (fork/b2/plan.md §3, §5): §2.2's structural trust
// lets the widened symbolic-choice `var` shape compile GENERICALLY, so an
// SF-6-REJECTED instantiation reaches the monomorphization-time payload
// check for the first time — and must land as the clean
// `ChoicePayloadNotTrivialInSpecific` diagnostic (the S3b eval hook), not a
// CARBON_CHECK crash, an unresolved-witness eval retry loop, or a silent
// compile.

// A defined non-adapter class: never an SF-6 payload scalar.
class Fat {
  var a: i32;
  var b: i32;
}

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Compiles generically post-B2a (the question.carbon WidenedVar shape): the
// symbolic specific's destroy answer is structural, and the payload check
// defers while any payload field is symbolic.
fn Widened(generic T: type) {
  var unused mr: MyResult(T, i32) = MyResult(T, i32).Failure(0);
}

fn Trigger() {
  // CHECK:STDERR:        ╭─┤ fail_sf6_rejected_instantiation.carbon:[[@LINE+33]]:3
  // CHECK:STDERR:        │ choice MyResult(T: type, E: type) {
  // CHECK:STDERR:        · ┬──────────────────────────────────
  // CHECK:STDERR:        · ╰──┤ choice alternative payload type `Fat` is not trivially copyable and
  // CHECK:STDERR:        ·    │ destructible in this specific
  // CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   var unused mr: MyResult(T, i32) = MyResult(T, i32).Failure(0);
  // CHECK:STDERR:        ·                  ┬───────────────
  // CHECK:STDERR:        ·                  ╰──┤ `MyResult(T, i32)` evaluates to incomplete type
  // CHECK:STDERR:        ·                     │ `MyResult(Fat, i32)`
  // CHECK:STDERR:        ·                     │ [IncompleteTypeInMonomorphization]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Widened(Fat);
  // CHECK:STDERR:        ·   ━━━┳━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: unable to monomorphize specific `Widened(Fat)`
  // CHECK:STDERR:        ·         ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_sf6_rejected_instantiation.carbon:[[@LINE-23]]:37
  // CHECK:STDERR:        │ choice MyResult(T: type, E: type) {
  // CHECK:STDERR:        · ┬──────────────────────────────────
  // CHECK:STDERR:        · ╰──┤ choice alternative payload type `Fat` is not trivially copyable and
  // CHECK:STDERR:        ·    │ destructible in this specific
  // CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused mr: MyResult(T, i32) = MyResult(T, i32).Failure(0);
  // CHECK:STDERR:        ·                                     ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                     ┗━━┫ error: unable to monomorphize specific
  // CHECK:STDERR:        ·                                        ┃        `Failure(i32)`
  // CHECK:STDERR:        ·                                        ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Widened(Fat);
}
