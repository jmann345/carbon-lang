// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_case_after_bind_error_arm.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_case_after_bind_error_arm.carbon

// The bind-pass-error carve-out (W-066 plan §1.8): `case b: bool` on an
// i32 scrutinee errors only in the BIND pass — it reaches the usefulness
// recording with a non-error pattern and a constant-true condition, and IS
// recorded as covering, matching the landed `has_irrefutable_arm`
// behavior (the test pass classified the arm irrefutable before the bind
// pass rejected it). The later `case 5` therefore STACKS a usefulness
// error on top of the arm's conversion error — intended and documented
// behavior, pinned here — and the `default` stacks a dead-`default`
// error the same way (W-078b; the covering prior is the bind-error arm).
fn F(x: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_case_after_bind_error_arm.carbon:[[@LINE+10]]:10
  // CHECK:STDERR: ->     │   match (x) {
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot implicitly convert expression of type `i32` to
  // CHECK:STDERR:        ·          │  ┃        `bool`
  // CHECK:STDERR:        ·          │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·          ╰────┤ type `i32` does not implement interface `Core.ImplicitAs(bool)`
  // CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (x) {
    case b: bool => { if (b) { return 1; } return 2; }
    // CHECK:STDERR:        ╭─┤ fail_case_after_bind_error_arm.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case b: bool => { if (b) { return 1; } return 2; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ pattern is fully covered by this prior arm
    // CHECK:STDERR:        ·          │ [MatchCaseNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     case 5 => { return 3; }
    // CHECK:STDERR:        ·     ┳━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `case` pattern never matches; every value it can match is
    // CHECK:STDERR:        ·        ┃        matched by a prior arm
    // CHECK:STDERR:        ·        ┃        [MatchCaseNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case 5 => { return 3; }
    // CHECK:STDERR:        ╭─┤ fail_case_after_bind_error_arm.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case b: bool => { if (b) { return 1; } return 2; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return 0; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return 0; }
  }
  return -1;
}
