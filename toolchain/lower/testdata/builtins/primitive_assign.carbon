// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/builtins/primitive_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/builtins/primitive_assign.carbon

// A call of the builtin is expanded in place: each function below is one
// `store` to `%a`, with no call. A `bool` is widened to `i8` for the store.

fn AssignInt(ref a: i32, b: i32) = "primitive_assign";
fn TestAssignInt(ref a: i32, b: i32) { AssignInt(ref a, b); }

fn AssignBool(ref a: bool, b: bool) = "primitive_assign";
fn TestAssignBool(ref a: bool, b: bool) { AssignBool(ref a, b); }

fn AssignPointer(ref a: i32*, b: i32*) = "primitive_assign";
fn TestAssignPointer(ref a: i32*, b: i32*) { AssignPointer(ref a, b); }
