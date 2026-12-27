// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/eval_musteval.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/eval_musteval.carbon

// --- no_eval.carbon

library "[[@TEST_NAME]]";

fn Basic(unused n: i32) {}
eval fn Eval(unused n: i32) {}

fn RuntimeArg(n: i32) {
  Basic(n);
  Eval(n);
}

// --- fail_no_eval_musteval.carbon

library "[[@TEST_NAME]]";

musteval fn MustEval(unused n: i32) {}

fn RuntimeArg(n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_no_eval_musteval.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ musteval fn MustEval(unused n: i32) {}
  // CHECK:STDERR:        ·             ────┬───
  // CHECK:STDERR:        ·                 ╰──┤ compile-time-only function declared here
  // CHECK:STDERR:        ·                    │ [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   MustEval(n);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: non-constant call to compile-time-only function
  // CHECK:STDERR:        ·           ┃        [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  MustEval(n);
}

// --- eval.carbon

library "[[@TEST_NAME]]";

fn Basic(unused n: i32) {}
eval fn Eval(unused n: i32) {}
musteval fn MustEval(unused n: i32) {}

fn CompileTimeArg() {
  Basic(1);
  Eval(1);
  MustEval(1);
}

// --- fail_todo_musteval_calls_musteval.carbon

library "[[@TEST_NAME]]";

musteval fn MustEval(unused n: i32) {}

// TODO: This should be accepted.
musteval fn CallMustEval(n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_todo_musteval_calls_musteval.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ musteval fn MustEval(unused n: i32) {}
  // CHECK:STDERR:        ·             ────┬───
  // CHECK:STDERR:        ·                 ╰──┤ compile-time-only function declared here
  // CHECK:STDERR:        ·                    │ [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   MustEval(n);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: non-constant call to compile-time-only function
  // CHECK:STDERR:        ·           ┃        [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  MustEval(n);
}

// --- symbolic_arg_initializing_result.carbon

library "[[@TEST_NAME]]";

// The result of these calls is initialized in a return slot. With an argument
// that depends on a generic parameter, the call's constant is symbolic, and its
// argument block holds `None` for the return slot.
eval fn Pair(n: i32) -> (i32, i32) { return (n, n); }
eval fn Fields(n: i32) -> {.a: i32, .b: i32} { return {.a = n, .b = n}; }
class Box { var v: i32; }
eval fn MakeBox(n: i32) -> Box { return {.v = n}; }

interface HasNumber { let Number: i32; }

fn First[T: HasNumber](unused x: T) -> i32 { return Pair(T.Number).0; }
fn B[T: HasNumber](unused x: T) -> i32 { return Fields(T.Number).b; }
fn V[T: HasNumber](unused x: T) -> i32 { return MakeBox(T.Number).v; }
