// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/returned_var_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/returned_var_destroy.carbon

// --- always_returned.carbon
library "[[@TEST_NAME]]";

// The scope of `s` can only be left by `return var`, so `s` is never destroyed
// and `T` needs no `Core.Destroy`.
fn G[T: Core.Copy](x: T, b: bool) -> T {
  if (b) {
    returned var s: T = x;
    return var;
  }
  return x;
}

// --- ordinary_var_unreachable_end.carbon
library "[[@TEST_NAME]]";

// The same holds for any variable: the end of the scope of `c` can't be
// reached, so `c` is never destroyed and `T` needs no `Core.Destroy`.
fn Forever[T: Core.Copy](x: T, b: bool) -> T {
  if (b) {
    var unused c: T = x;
    while (true) {}
  }
  return x;
}

// --- fail_left_without_return_var.carbon
library "[[@TEST_NAME]]";

// Leaving the scope of `r` destroys it, which needs `Core.Destroy`. The error
// points at the declaration.
fn G[T: Core.Copy](x: T, leave: bool) -> T {
  if (leave) {
    // CHECK:STDERR:        ╭─┤ fail_left_without_return_var.carbon:[[@LINE+14]]:14
    // CHECK:STDERR: ->     │     returned var r: T = x;
    // CHECK:STDERR:        ·              ┳━━━━━━━
    // CHECK:STDERR:        ·              ┗━━┫ error: cannot convert type `T` that implements `Core.Copy`
    // CHECK:STDERR:        ·                 ┃        into type implementing `Core.Destroy`
    // CHECK:STDERR:        ·                 ┃        [ConversionFailureFacetToFacet]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
    // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
    // CHECK:STDERR:        ·    ──────┬─────
    // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
    // CHECK:STDERR:        ·             │ [DeductionGenericHere]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    returned var r: T = x;
  }
  return x;
}
