// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/patterns/fail_error_beside_var.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/patterns/fail_error_beside_var.carbon

// An error in a pattern, or between a pattern and its scrutinee, must not keep
// the `var` patterns in it from being checked.

// --- fail_undeclared_type.carbon

library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_undeclared_type.carbon:[[@LINE+7]]:37
  // CHECK:STDERR: ->     │   let (var unused a: i32, unused b: Undeclared) = (1, 2);
  // CHECK:STDERR:        ·                                     ━━━━━┳━━━━
  // CHECK:STDERR:        ·                                          ┗━━┫ error: name `Undeclared` not found
  // CHECK:STDERR:        ·                                             ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let (var unused a: i32, unused b: Undeclared) = (1, 2);
  // CHECK:STDERR:        ╭─┤ fail_undeclared_type.carbon:[[@LINE+7]]:38
  // CHECK:STDERR: ->     │   let ((var unused c: i32, unused d: Undeclared), var unused e: i32) =
  // CHECK:STDERR:        ·                                      ━━━━┳━━━━━
  // CHECK:STDERR:        ·                                          ┗━━┫ error: name `Undeclared` not found
  // CHECK:STDERR:        ·                                             ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let ((var unused c: i32, unused d: Undeclared), var unused e: i32) =
      ((1, 2), 3);
}

// --- fail_wrong_size.carbon

library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_wrong_size.carbon:[[@LINE+7]]:7
  // CHECK:STDERR: ->     │   let (var unused a: i32, unused b: i32) = (1, 2, 3);
  // CHECK:STDERR:        ·       ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has 3
  // CHECK:STDERR:        ·               ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let (var unused a: i32, unused b: i32) = (1, 2, 3);
}

// --- fail_struct.carbon

library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_struct.carbon:[[@LINE+8]]:47
  // CHECK:STDERR: ->     │   let {.a = var unused a: i32, .b = unused b: Undeclared} = {.a = 1, .b = 2};
  // CHECK:STDERR:        ·                                               ┳━━━━━━━━━
  // CHECK:STDERR:        ·                                               ┗━━┫ error: name `Undeclared` not
  // CHECK:STDERR:        ·                                                  ┃        found
  // CHECK:STDERR:        ·                                                  ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let {.a = var unused a: i32, .b = unused b: Undeclared} = {.a = 1, .b = 2};
  // CHECK:STDERR:        ╭─┤ fail_struct.carbon:[[@LINE+10]]:54
  // CHECK:STDERR: ->     │   let {.a = var unused c: i32, .b = unused d: i32} = {.a = 1};
  // CHECK:STDERR:        ·                                                      ┳━━━━━━━
  // CHECK:STDERR:        ·                                                      ┗━━┫ error: missing value
  // CHECK:STDERR:        ·                                                         ┃        for field `b`
  // CHECK:STDERR:        ·                                                         ┃        in struct
  // CHECK:STDERR:        ·                                                         ┃        initialization
  // CHECK:STDERR:        ·                                                         ┃        [StructInitMissingFieldInLiteral]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let {.a = var unused c: i32, .b = unused d: i32} = {.a = 1};
}

// --- fail_file_scope.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_file_scope.carbon:[[@LINE+6]]:21
// CHECK:STDERR: ->     │ let (var a: i32, b: Undeclared) = (1, 2);
// CHECK:STDERR:        ·                     ━━━━━┳━━━━
// CHECK:STDERR:        ·                          ┗━━┫ error: name `Undeclared` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let (var a: i32, b: Undeclared) = (1, 2);
