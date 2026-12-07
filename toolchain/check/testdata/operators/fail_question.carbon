// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/fail_question.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/fail_question.carbon

// Postfix `?` rejections that need a user `Core.Try` impl in scope
// (fork/b1/plan.md §3 B1b): the operand rejection, the three
// captured-region positions (the §2.4 region-position policy, risk R-2's
// falsifiers), and the D3 no-conversion pin. The §2.6 no-choice-copy pin
// that lived here FIRED as designed (W-075 synthesized the choice
// `Core.Copy` witness) and moved to question.carbon's
// return_choice_binding.carbon as a positive pin. The pre-flight shapes
// that need no impl are in fail_question_preflight.carbon.

// --- fail_operand_not_try.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

fn Operand(x: i32) -> MyResult(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_operand_not_try.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   x?;
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: operand of `?` does not implement `Core.Try`
  // CHECK:STDERR:        ·    │  ┃        [QuestionOperandNotTry]
  // CHECK:STDERR:        ·    ╰────┤ type `i32` does not implement interface `Core.Try`
  // CHECK:STDERR:        ·         │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x?;
  return MyResult(i32, i32).Success(x);
}

// Type-position `?` at region depth 1: the operand is the TYPE `i32`, so
// this is the ordinary missing-impl rejection (`type` does not implement
// `Core.Try`) — fork/b1/plan.md §2.3, approval-gate item 7. Annotation
// positions are captured regions and take the region-policy rejection
// instead (fail_pattern_positions.carbon).
fn TypePosition() -> MyResult(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_operand_not_try.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   i32?;
  // CHECK:STDERR:        ·   ━━┳━
  // CHECK:STDERR:        ·     ┗━━┫ error: operand of `?` does not implement `Core.Try`
  // CHECK:STDERR:        ·     │  ┃        [QuestionOperandNotTry]
  // CHECK:STDERR:        ·     ╰────┤ type `type` does not implement interface `Core.Try`
  // CHECK:STDERR:        ·          │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  i32?;
  return MyResult(i32, i32).Success(0);
}

// --- fail_pattern_positions.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

fn H(n: i32) -> MyResult(i32, i32) { return MyResult(i32, i32).Success(n); }

// The three captured-region positions (fork/b1/plan.md §2.4's
// region-position policy): the operand H(...) and the enclosing return
// type both implement `Core.Try`, so each rejection below is provably the
// region policy, not a missing impl. A verifier crash, an orphaned
// return-terminated block, or a silent compile here falsifies the
// region-depth detection (risk R-2).
fn Guard(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  match (r) {
    // CHECK:STDERR:        ╭─┤ fail_pattern_positions.carbon:[[@LINE+8]]:31
    // CHECK:STDERR: ->     │ ...uccess(v: i32) if (H(v)? > 0) => { return MyResult(i32, i32).Success(v); }
    // CHECK:STDERR:        ·                       ┳━━━━
    // CHECK:STDERR:        ·                       ┗━━┫ error: `?` cannot be used inside a pattern, a `case`
    // CHECK:STDERR:        ·                          ┃        guard, or a binding's type expression
    // CHECK:STDERR:        ·                          ┃        [QuestionInPatternContext]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Success(v: i32) if (H(v)? > 0) => { return MyResult(i32, i32).Success(v); }
    case .Success(w: i32) => { return MyResult(i32, i32).Success(w); }
    case .Failure(e: i32) => { return MyResult(i32, i32).Failure(e); }
  }
  // Unreachable trailing return (reachability doesn't consult match
  // exhaustiveness — fork/b1/plan.md §2.6): a dead constructible value.
  return MyResult(i32, i32).Failure(0);
}

fn Annotation(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_pattern_positions.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   var y: r? = 0;
  // CHECK:STDERR:        ·          ┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: `?` cannot be used inside a pattern, a `case` guard, or a
  // CHECK:STDERR:        ·             ┃        binding's type expression
  // CHECK:STDERR:        ·             ┃        [QuestionInPatternContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var y: r? = 0;
  return MyResult(i32, i32).Success(y);
}

// Migrated from the B1a gate pin (fail_todo_question.carbon's type
// position): a type annotation is a captured region, so `var p: i32?`
// takes the region-policy rejection — recorded as superseding §2.3's
// missing-impl expectation for annotation positions (see the plan's dated
// divergence clause). The depth-1 type-position shape keeps the
// missing-impl rejection (fail_operand_not_try.carbon).
fn TypeAnnotation() -> MyResult(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_pattern_positions.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   var p: i32? = 0;
  // CHECK:STDERR:        ·          ┳━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: `?` cannot be used inside a pattern, a `case` guard, or a
  // CHECK:STDERR:        ·             ┃        binding's type expression
  // CHECK:STDERR:        ·             ┃        [QuestionInPatternContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var p: i32? = 0;
  return MyResult(i32, i32).Success(p);
}

// The `case` expression-pattern shape aborts checking at RF-4's
// non-constant-case TODO (after the region-policy rejection), so it is the
// subfile's LAST function: everything after a `context.TODO` abort would go
// unchecked, as the first regen proved when this function preceded the
// annotation shapes and silently un-pinned them.
fn ExprPattern(n: i32) -> MyResult(i32, i32) {
  match (n) {
    // CHECK:STDERR:        ╭─┤ fail_pattern_positions.carbon:[[@LINE+17]]:10
    // CHECK:STDERR: ->     │     case H(0)? => { return MyResult(i32, i32).Success(n); }
    // CHECK:STDERR:        ·          ┳━━━━
    // CHECK:STDERR:        ·          ┗━━┫ error: `?` cannot be used inside a pattern, a `case` guard, or a
    // CHECK:STDERR:        ·             ┃        binding's type expression
    // CHECK:STDERR:        ·             ┃        [QuestionInPatternContext]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_pattern_positions.carbon:[[@LINE+9]]:5
    // CHECK:STDERR: ->     │     case H(0)? => { return MyResult(i32, i32).Success(n); }
    // CHECK:STDERR:        ·     ━━┳━
    // CHECK:STDERR:        · ┏━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `match case expression pattern that is not a constant integer or `bool``
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case H(0)? => { return MyResult(i32, i32).Success(n); }
    default => { return MyResult(i32, i32).Failure(n); }
  }
}

// --- fail_no_conversion.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

// The D3 negative: with no user `ImplicitAs` from the operand's break
// type to the return type's break type, the `FromBreak` argument
// conversion — the ordinary call machinery — is what fails; no
// `?`-specific conversion path exists (fork/b1/plan.md §2.4 step 5).
class ErrA {
  adapt i32;
}

class ErrC {
  adapt i32;
}

fn Inner(n: i32) -> MyResult(i32, ErrA) {
  return MyResult(i32, ErrA).Failure(n as ErrA);
}

fn Outer(n: i32) -> MyResult(i32, ErrC) {
  // CHECK:STDERR:        ╭─┤ fail_no_conversion.carbon:[[@LINE+15]]:16
  // CHECK:STDERR:        │   fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
  // CHECK:STDERR:        ·                ──┬─
  // CHECK:STDERR:        ·                  ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var v: i32 = Inner(n)?;
  // CHECK:STDERR:        ·                ┳━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot implicitly convert expression of type `ErrA`
  // CHECK:STDERR:        ·                │  ┃        to `ErrC`
  // CHECK:STDERR:        ·                │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·                ╰────┤ type `ErrA` does not implement interface
  // CHECK:STDERR:        ·                     │ `Core.ImplicitAs(ErrC)`
  // CHECK:STDERR:        ·                     │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var v: i32 = Inner(n)?;
  return MyResult(i32, ErrC).Success(v);
}
