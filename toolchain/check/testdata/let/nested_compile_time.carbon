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
  // CHECK:STDERR:        ╭─┤ fail_nested_signature.carbon:[[@LINE+13]]:19
  // CHECK:STDERR:        │   fn Inner(generic N: i32, p: array(i32, W)*) -> i32 { return (*p)[0] + N; }
  // CHECK:STDERR:        ·                            ────────┬────────
  // CHECK:STDERR:        ·                                    ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                       │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Inner(2, &a);
  // CHECK:STDERR:        ·                   ┳━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                      ┃        `array(i32, (W).Convert())*` to `array(i32, 2)*`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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
  var c: C(1) = {.x = &a};
  return (*c.x)[0];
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
  // CHECK:STDERR:        ·          │  ┃        `compile-time call reading an enclosing constant`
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
  // CHECK:STDERR:        ·          │  ┃        `compile-time call reading an enclosing constant`
  // CHECK:STDERR:        ·          │  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ·          ╰────┤ in call to Get here [InCallToEvalFn]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get(1);
}
