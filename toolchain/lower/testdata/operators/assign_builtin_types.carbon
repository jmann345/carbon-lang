// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/assign_builtin_types.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/assign_builtin_types.carbon

// An assignment to a built-in type from the same type calls `Op` of the
// `final` impl of `Core.AssignWith`, which is the builtin
// `"primitive_assign"`. A call of a builtin is expanded in place: each of
// these five functions is one `store` to `%a`, with no call.

fn AssignI32(ref a: i32, b: i32) { a = b; }

fn AssignU8(ref a: u8, b: u8) { a = b; }

fn AssignF64(ref a: f64, b: f64) { a = b; }

fn AssignBool(ref a: bool, b: bool) { a = b; }

fn AssignPointer(ref a: i32*, b: i32*) { a = b; }

// The right operand is converted to `i64` where the assignment is written,
// and the result is stored.
fn AssignWider(ref a: i64, b: i32) { a = b; }

// The specific for `i32` calls the same builtin.
fn AssignSame[T: Core.Assign](ref dst: T, src: T) { dst = src; }

fn CallAssignSame(ref a: i32, b: i32) { AssignSame(ref a, b); }

// The specific for `i16` calls `Op` of the impl for a right operand that
// converts implicitly, which converts `u` and stores the result.
fn AssignFrom[U: Core.ImplicitAs(i32)](ref n: i32, u: U) { n = u; }

fn CallAssignFrom(ref n: i32, small: i16) { AssignFrom(ref n, small); }
