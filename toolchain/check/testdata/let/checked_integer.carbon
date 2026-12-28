// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/let/checked_integer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/let/checked_integer.carbon

// --- fail_tuple_index_after_pass.carbon

library "[[@TEST_NAME]]";

// Pass can use W as a checked argument. Forming that specific must
// leave W symbolic in the subsequent tuple selection.

fn Pass(generic N: i32, p: array(i32, N)*) -> i32 {
  return (*p)[0] + N;
}

fn Run() -> i32 {
  let generic W: i32 = 1;
  var a: array(i32, W);
  a[0] = 41;
  var pair: (i32, i32) = (13, Pass(W, &a));
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_after_pass.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   return pair.(W);
  // CHECK:STDERR:        ·          ━━━━┳━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: tuple index must be a constant [TupleIndexNotConstant]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return pair.(W);
}

// --- fail_distinct_bindings.carbon

library "[[@TEST_NAME]]";

// Two declarations create two symbols even with the same initializer.
// Reject using storage that depends on First in a call with Second.

fn Pass(generic N: i32, p: array(i32, N)*) -> i32 {
  return (*p)[0] + N;
}

fn Run() -> i32 {
  let generic First: i32 = 2;
  let generic Second: i32 = 2;
  var a: array(i32, First);
  a[0] = 40;
  // CHECK:STDERR:        ╭─┤ fail_distinct_bindings.carbon:[[@LINE+14]]:23
  // CHECK:STDERR:        │ fn Pass(generic N: i32, p: array(i32, N)*) -> i32 {
  // CHECK:STDERR:        ·                         ────────┬────────
  // CHECK:STDERR:        ·                                 ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                    │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Pass(Second, &a);
  // CHECK:STDERR:        ·                       ┳━
  // CHECK:STDERR:        ·                       ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                          ┃        `array(i32, (First).Convert())*` to
  // CHECK:STDERR:        ·                          ┃        `array(i32, (Second).Convert())*`
  // CHECK:STDERR:        ·                          ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Pass(Second, &a);
}

// --- fail_runtime_initializer.carbon

library "[[@TEST_NAME]]";

// Reject the initializer in Body. The caller passing a literal does
// not make an ordinary parameter a checked constant.

fn Body(n: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_runtime_initializer.carbon:[[@LINE+8]]:24
  // CHECK:STDERR: ->     │   let generic W: i32 = n;
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ error: initializer of compile-time `let` is not a
  // CHECK:STDERR:        ·                           ┃        constant
  // CHECK:STDERR:        ·                           ┃        [CompileTimeLetRequiresConstant]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let generic W: i32 = n;
  return W;
}

fn Run() -> i32 { return Body(42); }

// --- fail_literal_parameter.carbon

library "[[@TEST_NAME]]";

// Reject the pointer argument. The checked W does not identify the
// literal bound in Fixed's signature.

fn Fixed(p: array(i32, 2)*) -> i32 { return (*p)[0]; }

fn Run() -> i32 {
  let generic W: i32 = 2;
  var a: array(i32, W);
  a[0] = 42;
  // CHECK:STDERR:        ╭─┤ fail_literal_parameter.carbon:[[@LINE+12]]:16
  // CHECK:STDERR:        │ fn Fixed(p: array(i32, 2)*) -> i32 { return (*p)[0]; }
  // CHECK:STDERR:        ·          ────────┬────────
  // CHECK:STDERR:        ·                  ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Fixed(&a);
  // CHECK:STDERR:        ·                ┳━
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                   ┃        `array(i32, (W).Convert())*` to `array(i32, 2)*`
  // CHECK:STDERR:        ·                   ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Fixed(&a);
}

// --- fail_todo_deduced_result.carbon

library "[[@TEST_NAME]]";

class Packet(N: i32) { var id: i32; }

// W belongs to the body. A caller cannot use W in Make's signature.
fn Make() -> auto {
  let generic W: i32 = 3;
  // CHECK:STDERR:        ╭─┤ fail_todo_deduced_result.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return {.id = 42} as Packet(W);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·             ┃        `deduced return type depending on a local compile-time let`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.id = 42} as Packet(W);
}

// --- fail_todo_nested_parameter.carbon

library "[[@TEST_NAME]]";

class Packet(N: i32) { var id: i32; }

fn Outer() {
  let generic W: i32 = 2;
  // CHECK:STDERR:        ╭─┤ fail_todo_nested_parameter.carbon:[[@LINE+9]]:22
  // CHECK:STDERR: ->     │   fn Inner(p: Packet(W)*) -> i32 { return (*p).id; }
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Inner(p: Packet(W)*) -> i32 { return (*p).id; }
}

// --- fail_todo_nested_field.carbon

library "[[@TEST_NAME]]";

class Packet(N: i32) { var id: i32; }

fn Outer() {
  let generic W: i32 = 2;
  class View {
    // CHECK:STDERR:        ╭─┤ fail_todo_nested_field.carbon:[[@LINE+9]]:22
    // CHECK:STDERR: ->     │     var item: Packet(W)*;
    // CHECK:STDERR:        ·                      ┳
    // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `nested declaration depending on a local compile-time let`
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    var item: Packet(W)*;
  }
}
