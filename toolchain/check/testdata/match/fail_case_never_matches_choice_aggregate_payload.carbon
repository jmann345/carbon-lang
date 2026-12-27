// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_case_never_matches_choice_aggregate_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_case_never_matches_choice_aggregate_payload.carbon

// Usefulness of `case` patterns inside a choice alternative's tuple or struct
// payload. A struct pattern in a payload is compared by the payload's fields,
// so field order and omitted fields do not change which values it matches.

// --- reordered_struct_live.carbon
library "[[@TEST_NAME]]";

choice T { Size(s: {.w: i32, .h: i32}), E }

// The second arm matches `{.w = 7, .h = 1}`, which the first does not.
fn F(t: T) -> i32 {
  match (t) {
    case .Size({.w = 1, .h = h: i32}) => { return 100 + h; }
    case .Size({.h = 1, .w = w: i32}) => { return 200 + w; }
    case .Size({.h = 2, .w = w: i32}) => { return 300 + w; }
    default => { return 0; }
  }
  return -1;
}

// Different values, written in different field orders.
fn G(t: T) -> i32 {
  match (t) {
    case .Size({.w = 1, .h = 2}) => { return 1; }
    case .Size({.h = 1, .w = 2}) => { return 2; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_reordered_struct_dead.carbon
library "[[@TEST_NAME]]";

choice T { Size(s: {.w: i32, .h: i32}), E }

fn F(t: T) -> i32 {
  match (t) {
    case .Size({.w = 1, .h = h: i32}) => { return h; }
    // CHECK:STDERR:        ╭─┤ fail_reordered_struct_dead.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case .Size({.w = 1, .h = h: i32}) => { return h; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ pattern is fully covered by this prior arm
    // CHECK:STDERR:        ·          │ [MatchCaseNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     case .Size({.h = 2, .w = 1}) => { return 2; }
    // CHECK:STDERR:        ·     ┳━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `case` pattern never matches; every value it can match is
    // CHECK:STDERR:        ·        ┃        matched by a prior arm
    // CHECK:STDERR:        ·        ┃        [MatchCaseNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Size({.h = 2, .w = 1}) => { return 2; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_subset_struct_dead.carbon
library "[[@TEST_NAME]]";

choice T { Size(s: {.w: i32, .h: i32}), E }

fn F(t: T) -> i32 {
  match (t) {
    case .Size({.w = 1, _}) => { return 1; }
    // CHECK:STDERR:        ╭─┤ fail_subset_struct_dead.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case .Size({.w = 1, _}) => { return 1; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ pattern is fully covered by this prior arm
    // CHECK:STDERR:        ·          │ [MatchCaseNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     case .Size({.w = 1, .h = 2}) => { return 2; }
    // CHECK:STDERR:        ·     ┳━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `case` pattern never matches; every value it can match is
    // CHECK:STDERR:        ·        ┃        matched by a prior arm
    // CHECK:STDERR:        ·        ┃        [MatchCaseNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Size({.w = 1, .h = 2}) => { return 2; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_nested_tuple_dead.carbon
library "[[@TEST_NAME]]";

choice P { Position(at: (i32, (bool, i32))), E }

fn F(p: P) -> i32 {
  match (p) {
    // CHECK:STDERR:        ╭─┤ fail_nested_tuple_dead.carbon:[[@LINE+6]]:25
    // CHECK:STDERR: ->     │     case .Position((0, (b: bool, 5))) => { return 1; }
    // CHECK:STDERR:        ·                         ━━━┳━━━
    // CHECK:STDERR:        ·                            ┗━━┫ warning: binding `b` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Position((0, (b: bool, 5))) => { return 1; }
    case .Position((x: i32, (true, 6))) => { return x; }
    // CHECK:STDERR:        ╭─┤ fail_nested_tuple_dead.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case .Position((0, (b: bool, 5))) => { return 1; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ pattern is fully covered by this prior arm
    // CHECK:STDERR:        ·          │ [MatchCaseNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     case .Position((0, (false, 5))) => { return 3; }
    // CHECK:STDERR:        ·     ┳━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `case` pattern never matches; every value it can match is
    // CHECK:STDERR:        ·        ┃        matched by a prior arm
    // CHECK:STDERR:        ·        ┃        [MatchCaseNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Position((0, (false, 5))) => { return 3; }
    default => { return 0; }
  }
  return -1;
}
