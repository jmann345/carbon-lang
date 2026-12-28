// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/let/nested_compile_time.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/let/nested_compile_time.carbon

// Checking a nested declaration cannot use the initializer of a binding
// that is still symbolic in its enclosing function. Diagnose both forms of
// the call until the nested signature can represent that dependency.

// --- fail_nested_signature.carbon

library "[[@TEST_NAME]]";

fn Run() -> i32 {
  let generic W: i32 = 2;
  // CHECK:STDERR:        ╭─┤ fail_nested_signature.carbon:[[@LINE+9]]:42
  // CHECK:STDERR: ->     │   fn Inner(generic N: i32, p: array(i32, W)*) -> i32 { return (*p)[0] + N; }
  // CHECK:STDERR:        ·                                          ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Inner(generic N: i32, p: array(i32, W)*) -> i32 { return (*p)[0] + N; }
  var a: array(i32, W);
  a[0] = 40;
  return Inner(2, &a);
}

// --- fail_nested_literal.carbon

library "[[@TEST_NAME]]";

fn Run() -> i32 {
  let generic W: i32 = 2;
  // CHECK:STDERR:        ╭─┤ fail_nested_literal.carbon:[[@LINE+9]]:42
  // CHECK:STDERR: ->     │   fn Inner(generic N: i32, p: array(i32, W)*) -> i32 { return (*p)[0] + N; }
  // CHECK:STDERR:        ·                                          ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Inner(generic N: i32, p: array(i32, W)*) -> i32 { return (*p)[0] + N; }
  var a: array(i32, 2);
  a[0] = 40;
  return Inner(2, &a);
}

// A field can hide the same dependency in a class definition.

// --- fail_nested_class.carbon

library "[[@TEST_NAME]]";

fn Run() -> i32 {
  let generic W: i32 = 2;
  // CHECK:STDERR:        ╭─┤ fail_nested_class.carbon:[[@LINE+9]]:39
  // CHECK:STDERR: ->     │   class C(N: i32) { var x: array(i32, W)*; }
  // CHECK:STDERR:        ·                                       ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class C(N: i32) { var x: array(i32, W)*; }
  var a: array(i32, 2);
  a[0] = 42;
  // CHECK:STDERR:        ╭─┤ fail_nested_class.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   var c: C(1) = {.x = &a};
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `C(1)` into type implementing `Core.Destroy`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var c: C(1) = {.x = &a};
  return (*c.x)[0];
}

// A use after the diagnostic must not evaluate a discarded dependency
// in the caller. Cover both a function parameter and a class field.

// --- fail_nested_computed_param.carbon

library "[[@TEST_NAME]]";

eval fn Next(n: i32) -> i32 { return n + 1; }
fn Run() -> i32 {
  let generic W: i32 = 1;
  // CHECK:STDERR:        ╭─┤ fail_nested_computed_param.carbon:[[@LINE+9]]:31
  // CHECK:STDERR: ->     │   fn Inner(p: array(i32, Next(W))*) -> i32 { return (*p)[0]; }
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Inner(p: array(i32, Next(W))*) -> i32 { return (*p)[0]; }
  var a: array(i32, 2) = (42, 0);
  return Inner(&a);
}

// --- fail_nested_computed_field.carbon

library "[[@TEST_NAME]]";

eval fn Next(n: i32) -> i32 { return n + 1; }
fn Run() -> i32 {
  let generic W: i32 = 1;
  // CHECK:STDERR:        ╭─┤ fail_nested_computed_field.carbon:[[@LINE+9]]:36
  // CHECK:STDERR: ->     │   class C { var p: array(i32, Next(W))*; }
  // CHECK:STDERR:        ·                                    ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class C { var p: array(i32, Next(W))*; }
  var a: array(i32, 2) = (42, 0);
  // CHECK:STDERR:        ╭─┤ fail_nested_computed_field.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   var c: C = {.p = &a};
  // CHECK:STDERR:        ·   ━━━━┳━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot convert type `C` into type implementing `Core.Destroy`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var c: C = {.p = &a};
  return (*c.p)[0];
}

// Evaluating an alias can require actions from the enclosing body.

// --- fail_nested_alias_use.carbon

library "[[@TEST_NAME]]";

eval fn Next(n: i32) -> i32 { return n + 1; }

class Packet(N: i32) { var id: i32; }

fn Run() -> i32 {
  let generic W: i32 = 1;
  alias Payload = Packet(Next(W));
  fn Mid(id: i32) -> i32 {
    // CHECK:STDERR:        ╭─┤ fail_nested_alias_use.carbon:[[@LINE+9]]:12
    // CHECK:STDERR: ->     │     var p: Payload = {.id = id};
    // CHECK:STDERR:        ·            ━━━┳━━━
    // CHECK:STDERR:        · ┏━━━━━━━━━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    var p: Payload = {.id = id};
    return p.id;
  }
  return Mid(42);
}

// An unevaluated operand still occurs in the nested signature.

// --- fail_nested_typeof.carbon

library "[[@TEST_NAME]]";

fn Run() -> i32 {
  let generic W: i32 = 1;
  // CHECK:STDERR:        ╭─┤ fail_nested_typeof.carbon:[[@LINE+9]]:29
  // CHECK:STDERR: ->     │   fn Inner(unused n: typeof(W)) -> i32 { return 42; }
  // CHECK:STDERR:        ·                             ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Inner(unused n: typeof(W)) -> i32 { return 42; }
  return Inner(1);
}

// A compile-time call has no evaluation frame for the enclosing binding.

// --- fail_eval_plain.carbon

library "[[@TEST_NAME]]";

fn Run() -> i32 {
  let generic W: i32 = 42;
  eval fn Get() -> i32 { return W; }
  // CHECK:STDERR:        ╭─┤ fail_eval_plain.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return Get();
  // CHECK:STDERR:        ·          ┳━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·          │  ┃        `compile-time call reading an enclosing local `let``
  // CHECK:STDERR:        ·          │  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ·          ╰────┤ in call to Get here [InCallToEvalFn]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get();
}

// --- fail_musteval_generic.carbon

library "[[@TEST_NAME]]";

fn Run() -> i32 {
  let generic W: i32 = 42;
  musteval fn Get(generic N: i32) -> i32 { return (W + N) - 1; }
  // CHECK:STDERR:        ╭─┤ fail_musteval_generic.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return Get(1);
  // CHECK:STDERR:        ·          ┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·          │  ┃        `compile-time call reading an enclosing local `let``
  // CHECK:STDERR:        ·          │  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ·          ╰────┤ in call to Get here [InCallToEvalFn]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get(1);
}
