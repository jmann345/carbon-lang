// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/try.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/fail_question_preflight.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/fail_question_preflight.carbon

// The postfix `?` rejections that need no `Core.Try` impl (fork/b1/plan.md
// §2.4 step 1, §2.5): the pre-flight shapes — each diagnosed before the
// desugar emits a single inst. (The former unit-break-type subfile here,
// which pinned the SF-6 rejection of `Core.ControlFlow(i32, ())`, was the
// W-070 bound; it flipped positive at fork/eh/plan.md D-EH-2 and now lives
// in choice/unit_payload.carbon.) All run on the minimal `try` prelude, which
// has no `Try` impls at all — so the pre-flight rejections demonstrably fire
// before any impl lookup — and omits `EqWith`, so the desugar's
// discriminant test is never reached. The shapes needing a Try-implementing
// operand or a return type with a user `Core.Try` impl are in
// fail_question.carbon.

// --- fail_no_declared_return_type.carbon
library "[[@TEST_NAME]]";

// D4: `?` is unavailable in auto-return functions.
fn NoReturnType(x: i32) {
  // CHECK:STDERR:        ╭─┤ fail_no_declared_return_type.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn NoReturnType(x: i32) {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ there was no return type provided [ReturnTypeOmittedNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x?;
  // CHECK:STDERR:        ·   ┳━
  // CHECK:STDERR:        ·   ┗━━┫ error: `?` requires the enclosing function to have a declared return type
  // CHECK:STDERR:        ·      ┃        that implements `Core.Try`
  // CHECK:STDERR:        ·      ┃        [QuestionNoDeclaredReturnType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x?;
}

// --- fail_deduced_return_type.carbon
library "[[@TEST_NAME]]";

// D4 on upstream's deduced return types (UA-3): while `-> auto` is still being
// deduced the function has no declared return type, so `?` is rejected before
// the function's return information is queried.
fn AutoReturn(x: i32) -> auto {
  // CHECK:STDERR:        ╭─┤ fail_deduced_return_type.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn AutoReturn(x: i32) -> auto {
  // CHECK:STDERR:        · ───────────────┬───────────────
  // CHECK:STDERR:        ·                ╰──┤ return type of function is deduced [ReturnTypeIsDeducedNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x?;
  // CHECK:STDERR:        ·   ┳━
  // CHECK:STDERR:        ·   ┗━━┫ error: `?` requires the enclosing function to have a declared return type
  // CHECK:STDERR:        ·      ┃        that implements `Core.Try`
  // CHECK:STDERR:        ·      ┃        [QuestionNoDeclaredReturnType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x?;
  return x;
}

// --- fail_terse_body.carbon
library "[[@TEST_NAME]]";

// A terse `=>` body deduces its return type from the expression, which is the
// `?` itself here.
// CHECK:STDERR:        ╭─┤ fail_terse_body.carbon:[[@LINE+11]]:25
// CHECK:STDERR: ->     │ fn TerseBody(x: i32) => x?;
// CHECK:STDERR:        · ───────────┬─────────── ┳━
// CHECK:STDERR:        ·            │            ┗━━┫ error: `?` requires the enclosing function to have
// CHECK:STDERR:        ·            │               ┃        a declared return type that implements
// CHECK:STDERR:        ·            │               ┃        `Core.Try`
// CHECK:STDERR:        ·            │               ┃        [QuestionNoDeclaredReturnType]
// CHECK:STDERR:        ·            ╰─────────────────┤ return type of function is deduced
// CHECK:STDERR:        ·                              │ [ReturnTypeIsDeducedNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TerseBody(x: i32) => x?;

// --- fail_terse_method.carbon
library "[[@TEST_NAME]]";

class C {
  // CHECK:STDERR:        ╭─┤ fail_terse_method.carbon:[[@LINE+14]]:48
  // CHECK:STDERR: ->     │   fn TerseMethod(unused self: Self, x: i32) => x?;
  // CHECK:STDERR:        ·   ──────────────────────┬───────────────────── ┳━
  // CHECK:STDERR:        ·                         │                      ┗━━┫ error: `?` requires the
  // CHECK:STDERR:        ·                         │                         ┃        enclosing function to
  // CHECK:STDERR:        ·                         │                         ┃        have a declared
  // CHECK:STDERR:        ·                         │                         ┃        return type that
  // CHECK:STDERR:        ·                         │                         ┃        implements `Core.Try`
  // CHECK:STDERR:        ·                         │                         ┃        [QuestionNoDeclaredReturnType]
  // CHECK:STDERR:        ·                         ╰───────────────────────────┤ return type of function is
  // CHECK:STDERR:        ·                                                     │ deduced
  // CHECK:STDERR:        ·                                                     │ [ReturnTypeIsDeducedNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn TerseMethod(unused self: Self, x: i32) => x?;
}

// --- fail_file_scope.carbon
library "[[@TEST_NAME]]";

fn Get() -> i32 { return 1; }

// D4: file scope and global initializers have no function scope.
// CHECK:STDERR:        ╭─┤ fail_file_scope.carbon:[[@LINE+7]]:14
// CHECK:STDERR: ->     │ var g: i32 = Get()?;
// CHECK:STDERR:        ·              ━━━┳━━
// CHECK:STDERR:        ·                 ┗━━┫ error: `?` can only be used inside a function body
// CHECK:STDERR:        ·                    ┃        [QuestionOutsideFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var g: i32 = Get()?;

// --- fail_non_try_return_type.carbon
library "[[@TEST_NAME]]";

// The pre-flight witness lookup (fork/b1/plan.md §2.4, the A-1 correction):
// a non-`Try` return type is a targeted Error at the `?` with the
// return-type-here note — not a facet-conversion cascade at the `FromBreak`
// access.
fn Passthrough(x: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_non_try_return_type.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ fn Passthrough(x: i32) -> i32 {
  // CHECK:STDERR:        ·                           ─┬─
  // CHECK:STDERR:        ·                            ╰──┤ return type of function is `i32`
  // CHECK:STDERR:        ·                               │ [ReturnTypeHereNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x? + 1;
  // CHECK:STDERR:        ·          ┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: return type `i32` of the enclosing function does not
  // CHECK:STDERR:        ·             ┃        implement `Core.Try`
  // CHECK:STDERR:        ·             ┃        [QuestionReturnTypeNotTry]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x? + 1;
}

// --- fail_ref_return_form.carbon
library "[[@TEST_NAME]]";

// The desugar returns through the `InitForm` path only; `ref` (and other
// non-initializing) return forms are rejected up front.
fn RefReturn(p: i32*) -> ref i32 {
  // CHECK:STDERR:        ╭─┤ fail_ref_return_form.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn RefReturn(p: i32*) -> ref i32 {
  // CHECK:STDERR:        ·                          ───┬───
  // CHECK:STDERR:        ·                             ╰──┤ return form declared here [ReturnFormHereNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   (*p)?;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: `?` cannot be used in a function whose return uses a `ref` form or
  // CHECK:STDERR:        ·      ┃        a symbolic form
  // CHECK:STDERR:        ·      ┃        [QuestionNonInitReturnForm]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  (*p)?;
  return *p;
}

// --- fail_returned_var_scope.carbon
library "[[@TEST_NAME]]";

// A `returned var` in scope makes `return <expr>;` unavailable, and the `?`
// break path returns through exactly that initializing-expression form —
// rejected by the pre-flight (before the return-type `Try` check, so no
// impl is consulted: `i32` not implementing `Try` is never mentioned), not
// mid-desugar by return.cpp's "can only `return var;`" message.
fn WithReturnedVar(x: i32) -> i32 {
  returned var r: i32 = 0;
  // CHECK:STDERR:        ╭─┤ fail_returned_var_scope.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   returned var r: i32 = 0;
  // CHECK:STDERR:        ·                ───┬──
  // CHECK:STDERR:        ·                   ╰──┤ `returned var` was declared here [ReturnedVarHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x?;
  // CHECK:STDERR:        ·   ┳━
  // CHECK:STDERR:        ·   ┗━━┫ error: `?` cannot be used in the scope of a `returned var`; `?` returns
  // CHECK:STDERR:        ·      ┃        through an initializing expression
  // CHECK:STDERR:        ·      ┃        [QuestionInReturnedVarScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x?;
  return var;
}
