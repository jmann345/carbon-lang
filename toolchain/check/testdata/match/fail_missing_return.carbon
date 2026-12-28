// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_missing_return.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_missing_return.carbon

// --- fail_partial_arm.carbon
library "[[@TEST_NAME]]";

fn Partial(b: bool, c: bool) -> i32 {
  match (b) {
    case true => { if (c) { return 1; } }
    case false => { return 0; }
  }
// CHECK:STDERR:        ╭─┤ fail_partial_arm.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}

// --- fail_guarded_exit.carbon
library "[[@TEST_NAME]]";

// A successful guard can enter an arm that completes normally.
fn GuardedExit(b: bool, c: bool) -> i32 {
  match (b) {
    default if (c) => {}
    case true => { return 1; }
    case false => { return 0; }
  }
// CHECK:STDERR:        ╭─┤ fail_guarded_exit.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}

// --- fail_guarded_coverage.carbon
library "[[@TEST_NAME]]";

// Even a literal guard contributes no coverage. Keep both the
// nonexhaustive-match and missing-return diagnostics.
fn GuardedCoverage(b: bool) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_guarded_coverage.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   match (b) {
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: `match` on `bool` has no `default` arm and does not cover value
  // CHECK:STDERR:        ·      ┃        `false`
  // CHECK:STDERR:        ·      ┃        [MatchNonexhaustiveBool]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (b) {
    case true => { return 1; }
    case false if (true) => { return 0; }
  }
// CHECK:STDERR:        ╭─┤ fail_guarded_coverage.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}
