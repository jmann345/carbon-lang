// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/call.carbon

// --- dependent_call_nonconst_arg.carbon
library "[[@TEST_NAME]]";

class X {}
class Y {}
fn F[template G: type](H: G, x: X) {
  H(x);
}
fn TakeX(unused x: X) {}

fn GoodCall(x: X) { F(TakeX, x); }

// --- dependent_call_two_callees.carbon
library "[[@TEST_NAME]]";

class X {}
fn F[template G: type](H: G, x: X) {
  H(x);
}
fn TakeX(unused x: X) {}
fn AlsoTakeX(unused x: X) {}

fn GoodCalls(x: X) {
  F(TakeX, x);
  F(AlsoTakeX, x);
}

// --- dependent_call_struct_literal_arg_with_field_default.carbon
library "[[@TEST_NAME]]";

class D {
  var a: ();
  var b: () = ();
}
class K {
  fn Take(unused d: D) {}
}
fn F(template T: type) {
  T.Take({.a = ()});
}

// CHECK:STDERR:        ╭─┤ dependent_call_struct_literal_arg_with_field_default.carbon:[[@LINE+13]]:17
// CHECK:STDERR:        │   T.Take({.a = ()});
// CHECK:STDERR:        ·          ┬────────
// CHECK:STDERR:        ·          ╰──┤ `Core.SelfDestruct` implicitly referenced here, but package `Core`
// CHECK:STDERR:        ·             │ not found
// CHECK:STDERR:        ·             │ [CoreNotFound]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GoodCall() { F(K); }
// CHECK:STDERR:        ·                 ┳
// CHECK:STDERR:        ·                 ┗━━┫ error: unable to monomorphize specific `F(K)`
// CHECK:STDERR:        ·                    ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GoodCall() { F(K); }
