// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_binding_scope.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_binding_scope.carbon

// Case-arm bindings are scoped to their own arm: they are not visible in
// sibling arms nor after the `match` statement (re-platform plan S2b name
// scope discipline).

// --- fail_sibling_arm.carbon
library "[[@TEST_NAME]]";

fn F(x: i32) -> i32 {
  match (x) {
    case a: i32 => { return a; }
    // CHECK:STDERR:        ╭─┤ fail_sibling_arm.carbon:[[@LINE+19]]:5
    // CHECK:STDERR:        │     case a: i32 => { return a; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return a; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_sibling_arm.carbon:[[@LINE+6]]:25
    // CHECK:STDERR: ->     │     default => { return a; }
    // CHECK:STDERR:        ·                         ┳
    // CHECK:STDERR:        ·                         ┗━━┫ error: name `a` not found [NameNotFound]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return a; }
  }
  return -1;
}

// --- fail_after_match.carbon
library "[[@TEST_NAME]]";

fn G(x: i32) -> i32 {
  match (x) {
    case b: i32 => { return b; }
  }
  // CHECK:STDERR:        ╭─┤ fail_after_match.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   return b;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: name `b` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return b;
}
