// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/function_ptr_across_files.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/function_ptr_across_files.carbon

// --- point.h

struct Point { int x; };
using PointFn = int (*)(Point*);
using IntFn = int (*)(int);
typedef void (*NoReturnFn)() __attribute__((noreturn));

// --- library.carbon
library "[[@TEST_NAME]]";

import Cpp library "point.h";

fn TakePointFn(f: Cpp.PointFn);
fn TakeIntFn(f: Cpp.IntFn);
fn TakeNoReturnFn(f: Cpp.NoReturnFn);
fn ReturnPointFn() -> Cpp.PointFn;

// --- same_type.carbon
library "[[@TEST_NAME]]";

import library "library";
import Cpp library "point.h";

fn F(point_fn: Cpp.PointFn, int_fn: Cpp.IntFn) {
  //@dump-sem-ir-begin
  TakePointFn(point_fn);
  TakeIntFn(int_fn);
  //@dump-sem-ir-end
}

// --- type_with_another_name.carbon
library "[[@TEST_NAME]]";

import library "library";
import Cpp inline '''
typedef int (*Callback)(int);
''';

// The type names no declaration, so this file has the same one.
fn F(callback: Cpp.Callback) {
  TakeIntFn(callback);
}

// --- fail_other_type.carbon
library "[[@TEST_NAME]]";

import library "library";
import Cpp inline '''
using Callback = long (*)(int);
''';

fn F(callback: Cpp.Callback) {
  // CHECK:STDERR:        ╭─┤ fail_other_type.carbon:[[@LINE+13]]:13
  // CHECK:STDERR: ->     │   TakeIntFn(callback);
  // CHECK:STDERR:        ·             ┳━━━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot implicitly convert expression of type `Callback`
  // CHECK:STDERR:        ·                ┃        to `<C++ type int (*)(int)>`
  // CHECK:STDERR:        ·                ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ library.carbon
  // CHECK:STDERR:        │ fn TakeIntFn(f: Cpp.IntFn);
  // CHECK:STDERR:        ·              ──────┬─────
  // CHECK:STDERR:        ·                    ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeIntFn(callback);
}

// --- fail_without_declaration.carbon
// CHECK:STDERR: fail_without_declaration.carbon: error: semantics TODO: `Unsupported: Importing C++ function pointer type `int (*)(struct Point *)` indirectly` [SemanticsTodo]
// CHECK:STDERR:
library "[[@TEST_NAME]]";

import library "library";
import Cpp;

// This file has no `Point`.
fn F() {
  TakePointFn;
}

// --- fail_result_without_declaration.carbon
// CHECK:STDERR: fail_result_without_declaration.carbon: error: semantics TODO: `Unsupported: Importing C++ function pointer type `int (*)(struct Point *)` indirectly` [SemanticsTodo]
// CHECK:STDERR:
library "[[@TEST_NAME]]";

import library "library";
import Cpp;

// Two instructions of `ReturnPointFn` have its type, but this is one error.
fn F() {
  ReturnPointFn;
}

// --- fail_todo_attribute.carbon
// CHECK:STDERR: fail_todo_attribute.carbon: error: semantics TODO: `Unsupported: Importing C++ function pointer type `void (*)(void) __attribute__((noreturn))` indirectly` [SemanticsTodo]
// CHECK:STDERR:
library "[[@TEST_NAME]]";

import library "library";
import Cpp library "point.h";

fn F() {
  TakeNoReturnFn;
}

// CHECK:STDOUT: --- same_type.carbon = $same_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.510: type = cpp_fn_ptr_type clang_function_pointer_type55000000 [concrete]
// CHECK:STDOUT:   %.a69: type = cpp_fn_ptr_type clang_function_pointer_type55000001 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %TakePointFn.type: type = fn_type @TakePointFn [concrete]
// CHECK:STDOUT:   %TakePointFn: %TakePointFn.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakeIntFn.type: type = fn_type @TakeIntFn [concrete]
// CHECK:STDOUT:   %TakeIntFn: %TakeIntFn.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.TakePointFn: %TakePointFn.type = import_ref Main//library, TakePointFn, loaded [concrete = constants.%TakePointFn]
// CHECK:STDOUT:   %Main.TakeIntFn: %TakeIntFn.type = import_ref Main//library, TakeIntFn, loaded [concrete = constants.%TakeIntFn]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%point_fn.param: %.510, %int_fn.param: %.a69) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %TakePointFn.ref: %TakePointFn.type = name_ref TakePointFn, imports.%Main.TakePointFn [concrete = constants.%TakePointFn]
// CHECK:STDOUT:   %point_fn.ref: %.510 = name_ref point_fn, %point_fn
// CHECK:STDOUT:   %TakePointFn.call: init %empty_tuple.type = call %TakePointFn.ref(%point_fn.ref)
// CHECK:STDOUT:   %TakeIntFn.ref: %TakeIntFn.type = name_ref TakeIntFn, imports.%Main.TakeIntFn [concrete = constants.%TakeIntFn]
// CHECK:STDOUT:   %int_fn.ref: %.a69 = name_ref int_fn, %int_fn
// CHECK:STDOUT:   %TakeIntFn.call: init %empty_tuple.type = call %TakeIntFn.ref(%int_fn.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
