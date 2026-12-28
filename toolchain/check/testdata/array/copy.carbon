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

// --- fail_uncopyable_element.carbon
library "[[@TEST_NAME]]";

class NC { var v: i32; }

// An array is copyable only if its element type is.
// CHECK:STDERR:        ╭─┤ fail_uncopyable_element.carbon:[[@LINE+21]]:48
// CHECK:STDERR: ->     │ fn F(a: array(NC, 2)) -> array(NC, 2) { return a; }
// CHECK:STDERR:        ·                                                ┳
// CHECK:STDERR:        ·                                                ┗━━┫ error: cannot copy value of
// CHECK:STDERR:        ·                                                   ┃        type `array(NC, 2)`
// CHECK:STDERR:        ·                                                   ┃        [CopyOfUncopyableType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/array.carbon:57:16
// CHECK:STDERR: ->     │     while (i < N) {
// CHECK:STDERR:        ·                ┳
// CHECK:STDERR:        ·                ┗━━┫ error: integer value 1000000000000 too large for type `i32`
// CHECK:STDERR:        ·                   ┃        [IntTooLargeForType]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_bound_too_large.carbon
// CHECK:STDERR:        │ fn F(a: array(i8, 1000000000000)) -> array(i8, 1000000000000) { return a; }
// CHECK:STDERR:        ·                                                                        ┬
// CHECK:STDERR:        · ╭──────────────────────────────────────────────────────────────────────╯
// CHECK:STDERR:        · │ in monomorphization of `Op(1000000000000)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(a: array(NC, 2)) -> array(NC, 2) { return a; }

// --- fail_bound_too_large.carbon
library "[[@TEST_NAME]]";

// An array is indexed by an `i32`, so an array with more elements than an
// `i32` can count is not copied.
fn F(a: array(i8, 1000000000000)) -> array(i8, 1000000000000) { return a; }
