// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/slice/fail_basic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/slice/fail_basic.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): the pinned 0.1 limits of
// `Core.Slice(T)`.

// --- fail_subscript_i32.carbon

library "[[@TEST_NAME]]";

// Subscripts are `i64`; only an integer LITERAL converts (the literal-subscript
// rule, check/handle_index.cpp), so an `i32` value needs an explicit `as i64`.
// Predicted `MissingImplInMemberAccess` "cannot access member of interface
// `Core.IndexWith(i32)` in type `Core.Slice(i32)` that does not implement that
// interface".
fn I(s: Core.Slice(i32), i: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_subscript_i32.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return s[i];
  // CHECK:STDERR:        ·          ┳━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot access member of interface `Core.IndexWith(i32)` in
  // CHECK:STDERR:        ·             ┃        type `Core.Slice(i32 as Core.Copy & Core.Destroy)` that
  // CHECK:STDERR:        ·             ┃        does not implement that interface
  // CHECK:STDERR:        ·             ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return s[i];
}

// --- fail_array_value_no_conversion.carbon

library "[[@TEST_NAME]]";

// D-SL-2's pin: there is no implicit conversion from an array VALUE; views
// are formed from `&a`. Predicted `ConversionFailure` "cannot implicitly
// convert expression of type `array(i32, 4)` to `Core.Slice(i32)`".
fn V(a: array(i32, 4)) {
  // CHECK:STDERR:        ╭─┤ fail_array_value_no_conversion.carbon:[[@LINE+19]]:28
  // CHECK:STDERR: ->     │   let s: Core.Slice(i32) = a;
  // CHECK:STDERR:        ·                            ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type `array(i32, 4)` to
  // CHECK:STDERR:        · ┃        `Core.Slice(i32 as Core.Copy & Core.Destroy)`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        · ╭──────────────────────────╯
  // CHECK:STDERR:        · │ type `array(i32, 4)` does not implement interface
  // CHECK:STDERR:        · │ `Core.ImplicitAs(Core.Slice(i32 as Core.Copy & Core.Destroy))`
  // CHECK:STDERR:        · │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_array_value_no_conversion.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   let s: Core.Slice(i32) = a;
  // CHECK:STDERR:        ·       ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `s` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let s: Core.Slice(i32) = a;
}

// --- fail_non_copy_element.carbon

library "[[@TEST_NAME]]";

// The element constraint `T: Copy & Destroy` (D-SL-1). Predicted
// `ConversionFailureTypeToFacet` "cannot convert type `NoCopy` into type
// implementing `Core.Copy & Core.Destroy`".
class NoCopy {}

// CHECK:STDERR:        ╭─┤ fail_non_copy_element.carbon:[[@LINE+14]]:9
// CHECK:STDERR: ->     │ fn N(s: Core.Slice(NoCopy));
// CHECK:STDERR:        ·         ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: cannot convert type `NoCopy` into type implementing
// CHECK:STDERR:        ·            ┃        `Core.Copy & Core.Destroy`
// CHECK:STDERR:        ·            ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/slice.carbon
// CHECK:STDERR:        │ class Slice(T: Copy & Destroy) {
// CHECK:STDERR:        ·             ────────┬────────
// CHECK:STDERR:        ·                     ╰──┤ initializing generic parameter `T` declared here
// CHECK:STDERR:        ·                        │ [InitializingGenericParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn N(s: Core.Slice(NoCopy));
