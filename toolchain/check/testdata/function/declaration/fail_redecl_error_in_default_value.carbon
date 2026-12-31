// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/declaration/fail_redecl_error_in_default_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/declaration/fail_redecl_error_in_default_value.carbon

// --- fail_redecl.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_redecl.carbon:[[@LINE+8]]:15
// CHECK:STDERR: ->     │ fn F(a: i32 = true);
// CHECK:STDERR:        ·               ┳━━━
// CHECK:STDERR:        ·               ┗━━┫ error: cannot implicitly convert expression of type `bool` to
// CHECK:STDERR:        ·                  ┃        `i32`
// CHECK:STDERR:        ·                  ┃        [ConversionFailure]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(a: i32 = true);
// CHECK:STDERR:        ╭─┤ fail_redecl.carbon:[[@LINE+8]]:22
// CHECK:STDERR: ->     │ fn F(unused a: i32 = true) {}
// CHECK:STDERR:        ·                      ┳━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: cannot implicitly convert expression of type
// CHECK:STDERR:        ·                         ┃        `bool` to `i32`
// CHECK:STDERR:        ·                         ┃        [ConversionFailure]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(unused a: i32 = true) {}

// CHECK:STDERR:        ╭─┤ fail_redecl.carbon:[[@LINE+8]]:32
// CHECK:STDERR: ->     │ fn InPattern((a: i32, b: i32 = true));
// CHECK:STDERR:        ·                                ┳━━━
// CHECK:STDERR:        ·                                ┗━━┫ error: cannot implicitly convert expression
// CHECK:STDERR:        ·                                   ┃        of type `bool` to `i32`
// CHECK:STDERR:        ·                                   ┃        [ConversionFailure]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn InPattern((a: i32, b: i32 = true));
fn InPattern((unused a: i32, unused b: i32 = 2)) {}
