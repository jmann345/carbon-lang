// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/string/fail_string_buf.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/string/fail_string_buf.carbon

// Fork (ST-1, fork/string/plan.md §4): the pinned 0.1 limits of
// `Core.StringBuf` (D-ST-5, D-ST-6).

// --- fail_copy.carbon

library "[[@TEST_NAME]]";

fn C(s: Core.StringBuf) {
  // CHECK:STDERR:        ╭─┤ fail_copy.carbon:[[@LINE+11]]:34
  // CHECK:STDERR: ->     │   var unused t: Core.StringBuf = s;
  // CHECK:STDERR:        ·                                  ┳
  // CHECK:STDERR:        ·                                  ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·                                  │  ┃        `StringBuf`
  // CHECK:STDERR:        ·                                  │  ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ·                                  ╰────┤ type `Core.StringBuf` does not implement
  // CHECK:STDERR:        ·                                       │ interface `Core.Copy`
  // CHECK:STDERR:        ·                                       │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused t: Core.StringBuf = s;
}

// --- fail_return_var.carbon

library "[[@TEST_NAME]]";

fn R() -> Core.StringBuf {
  var s: Core.StringBuf = Core.StringBuf.Make("x");
  // CHECK:STDERR:        ╭─┤ fail_return_var.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return s;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `StringBuf`
  // CHECK:STDERR:        ·          │  ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ·          ╰────┤ type `Core.StringBuf` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return s;
}

// --- fail_unformed.carbon

library "[[@TEST_NAME]]";

fn U() {
  // CHECK:STDERR:        ╭─┤ fail_unformed.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused u: Core.StringBuf;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Core.StringBuf` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.DefaultOrUnformed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused u: Core.StringBuf;
}

// --- fail_view_to_owned.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_view_to_owned.carbon:[[@LINE+12]]:34
// CHECK:STDERR: ->     │ fn V(v: str) -> Core.StringBuf { return v; }
// CHECK:STDERR:        ·                                  ┳━━━━━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: cannot implicitly convert
// CHECK:STDERR:        ·                                  │  ┃        expression of type `str` to
// CHECK:STDERR:        ·                                  │  ┃        `Core.StringBuf`
// CHECK:STDERR:        ·                                  │  ┃        [ConversionFailure]
// CHECK:STDERR:        ·                                  ╰────┤ type `str` does not implement interface
// CHECK:STDERR:        ·                                       │ `Core.ImplicitAs(Core.StringBuf)`
// CHECK:STDERR:        ·                                       │ [MissingImplInMemberAccessInContext]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn V(v: str) -> Core.StringBuf { return v; }
