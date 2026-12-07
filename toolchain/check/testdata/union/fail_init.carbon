// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/fail_init.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/fail_init.carbon

// A struct literal converts to a union only when it designates exactly one
// field (docs/design/unions.md, "Initialization and assignment").

// --- fail_two_fields.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_two_fields.carbon:[[@LINE+8]]:23
  // CHECK:STDERR: ->     │   var u: IntOrBytes = {.word = 1, .bytes = (0, 0, 0, 0)};
  // CHECK:STDERR:        ·                       ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: initializer for union `IntOrBytes` must
  // CHECK:STDERR:        ·                          ┃        designate exactly one field; found 2
  // CHECK:STDERR:        ·                          ┃        [UnionInitNotSingleField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var u: IntOrBytes = {.word = 1, .bytes = (0, 0, 0, 0)};
  return u.word;
}

// --- fail_zero_fields.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_zero_fields.carbon:[[@LINE+8]]:23
  // CHECK:STDERR: ->     │   var u: IntOrBytes = {};
  // CHECK:STDERR:        ·                       ┳━
  // CHECK:STDERR:        ·                       ┗━━┫ error: initializer for union `IntOrBytes` must
  // CHECK:STDERR:        ·                          ┃        designate exactly one field; found 0
  // CHECK:STDERR:        ·                          ┃        [UnionInitNotSingleField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var u: IntOrBytes = {};
  return u.word;
}

// --- fail_unknown_field.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_unknown_field.carbon:[[@LINE+7]]:23
  // CHECK:STDERR: ->     │   var u: IntOrBytes = {.nope = 1};
  // CHECK:STDERR:        ·                       ━━┳━━━━━━━━
  // CHECK:STDERR:        ·                         ┗━━┫ error: union `IntOrBytes` has no field named `nope`
  // CHECK:STDERR:        ·                            ┃        [UnionInitUnknownField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var u: IntOrBytes = {.nope = 1};
  return u.word;
}

// --- fail_element_conversion.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_element_conversion.carbon:[[@LINE+11]]:23
  // CHECK:STDERR: ->     │   var u: IntOrBytes = {.word = "text"};
  // CHECK:STDERR:        ·                       ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                       │  ┃        `str` to `i32`
  // CHECK:STDERR:        ·                       │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·                       ╰────┤ type `str` does not implement interface
  // CHECK:STDERR:        ·                            │ `Core.ImplicitAs(i32)`
  // CHECK:STDERR:        ·                            │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var u: IntOrBytes = {.word = "text"};
  return u.word;
}

// --- fail_scalar_init.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_scalar_init.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   var u: IntOrBytes = 5;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Core.IntLiteral` to
  // CHECK:STDERR:        ·   │  ┃        `IntOrBytes`
  // CHECK:STDERR:        ·   │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·   ╰────┤ type `Core.IntLiteral` does not implement interface
  // CHECK:STDERR:        ·        │ `Core.ImplicitAs(IntOrBytes)`
  // CHECK:STDERR:        ·        │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var u: IntOrBytes = 5;
  return u.word;
}
