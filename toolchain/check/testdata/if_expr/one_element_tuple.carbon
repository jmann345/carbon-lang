// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/if_expr/one_element_tuple.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/if_expr/one_element_tuple.carbon

// The value of a tuple with one element is a copy, but it can hold the address
// of that element, which is in a temporary of the arm here.

// --- fail_todo_class.carbon

library "[[@TEST_NAME]]";

class C {
  var x: i32;

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn One(x: i32) -> (C,);
fn F(b: bool) {
  // CHECK:STDERR:        ╭─┤ fail_todo_class.carbon:[[@LINE+9]]:29
  // CHECK:STDERR: ->     │   let unused t: (C,) = if b then One(1) else One(2);
  // CHECK:STDERR:        ·                             ━━━━━┳━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused t: (C,) = if b then One(1) else One(2);
}

// --- fail_todo_generic.carbon

library "[[@TEST_NAME]]";

fn Same[T: Core.Destroy](x: T) -> T;
fn G[T: Core.Copy & Core.Destroy](b: bool, x: T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_generic.carbon:[[@LINE+9]]:29
  // CHECK:STDERR: ->     │   let unused t: (T,) = if b then (Same(x),) else (x,);
  // CHECK:STDERR:        ·                             ━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused t: (T,) = if b then (Same(x),) else (x,);
}
