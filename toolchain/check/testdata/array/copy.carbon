// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/array/copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/array/copy.carbon

// --- return.carbon
library "[[@TEST_NAME]]";

// An array value is copied element by element.
fn Ret(a: array(i32, 2)) -> array(i32, 2) { return a; }

fn Var(a: array(i32, 2)) -> i32 {
  var b: array(i32, 2) = a;
  return b[1];
}

// --- generic.carbon
library "[[@TEST_NAME]]";

// An array of copyable elements implements `Core.Copy`, also inside a struct
// or tuple.
fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn F(a: array(i32, 2)) -> array(i32, 2) { return Dup(a); }
fn G(a: array(array(i32, 2), 2)) -> array(array(i32, 2), 2) {
  return Dup(a);
}
fn H(s: {.a: array(i32, 2)}) -> {.a: array(i32, 2)} { return Dup(s); }

// A symbolic bound is copied in each specific.
fn K[N: Core.IntLiteral](a: array(i32, N)) -> array(i32, N) { return a; }
fn CallK(a: array(i32, 3)) -> array(i32, 3) { return K(a); }

// --- user_impl.carbon
library "[[@TEST_NAME]]";

// A program's own `impl` for an array type is used in place of the
// element-wise copy.
class C {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

impl array(C, 2) as Core.Copy {
  fn Op(self) -> Self { return (self[1], self[0]); }
}

fn F(a: array(C, 2)) -> array(C, 2) { return a; }

// --- fail_uncopyable_element.carbon
library "[[@TEST_NAME]]";

class NC { var v: i32; }

// An array is copyable only if its element type is.
// CHECK:STDERR:        ╭─┤ fail_uncopyable_element.carbon:[[@LINE+8]]:48
// CHECK:STDERR: ->     │ fn F(a: array(NC, 2)) -> array(NC, 2) { return a; }
// CHECK:STDERR:        ·                                                ┳
// CHECK:STDERR:        ·                                                ┗━━┫ error: cannot copy value of
// CHECK:STDERR:        ·                                                   ┃        type `array(NC, 2)`
// CHECK:STDERR:        ·                                                   ┃        [CopyOfUncopyableType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(a: array(NC, 2)) -> array(NC, 2) { return a; }
