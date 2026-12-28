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

// --- fail_generic_payload_struct_dead.carbon
library "[[@TEST_NAME]]";

choice P(T: type) { A(x: (T, {.a: i32, .b: i32})), N }

// Slots are keyed by the payload's types in the scrutinee's specific, here a
// symbolic one: the second arm is dead, the third is live.
fn F[T: type](p: P(T)) -> i32 {
  match (p) {
    case .A((_: T, {.a = 1, _})) => { return 1; }
    // CHECK:STDERR:        ╭─┤ fail_generic_payload_struct_dead.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case .A((_: T, {.a = 1, _})) => { return 1; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ pattern is fully covered by this prior arm
    // CHECK:STDERR:        ·          │ [MatchCaseNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     case .A((_: T, {.b = 2, .a = 1})) => { return 2; }
    // CHECK:STDERR:        ·     ┳━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `case` pattern never matches; every value it can match is
    // CHECK:STDERR:        ·        ┃        matched by a prior arm
    // CHECK:STDERR:        ·        ┃        [MatchCaseNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .A((_: T, {.b = 2, .a = 1})) => { return 2; }
    case .A((_: T, {.b = 1, .a = 2})) => { return 3; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_todo_tuple_pattern_for_struct_payload.carbon
library "[[@TEST_NAME]]";

choice T { Size(s: {.w: i32, .h: i32}), E }

// TODO: A tuple pattern for a struct payload should be diagnosed as a type
// mismatch, not as an unsupported `case` pattern.
fn F(t: T) -> i32 {
  match (t) {
    // CHECK:STDERR:        ╭─┤ fail_todo_tuple_pattern_for_struct_payload.carbon:[[@LINE+9]]:5
    // CHECK:STDERR: ->     │     case .Size((1, 2)) => { return 1; }
    // CHECK:STDERR:        ·     ━━┳━
    // CHECK:STDERR:        · ┏━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `match `case` pattern other than an integer literal, or a case guard`
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Size((1, 2)) => { return 1; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_todo_non_copyable_adapter_payload.carbon
library "[[@TEST_NAME]]";

class W {
  adapt i32;
}

// TODO: An adapter over a scalar without a `Copy` impl is admitted as a
// payload, then fails when the payload is copied, with the diagnostic at the
// `choice` declaration. Either copy it as the scalar it adapts, or reject the
// payload type with a diagnostic at the alternative.
// CHECK:STDERR:        ╭─┤ fail_todo_non_copyable_adapter_payload.carbon:[[@LINE+8]]:16
// CHECK:STDERR: ->     │ choice C { Hold(w: W), N }
// CHECK:STDERR:        ·                ┳━━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                   ┃        `choice alternative payload that cannot be copied`
// CHECK:STDERR:        ·                   ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice C { Hold(w: W), N }

fn F(c: C) -> C {
  var d: C = c;
  return d;
}

// --- fail_bool_union_in_payload_dead.carbon
library "[[@TEST_NAME]]";

choice Flag { Set(on: bool), Unset }

// `true` and `false` together cover the payload, so the third arm is dead.
fn F(f: Flag) -> i32 {
  match (f) {
    case .Set(true) => { return 1; }
    case .Set(false) => { return 2; }
    // CHECK:STDERR:        ╭─┤ fail_bool_union_in_payload_dead.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   match (f) {
    // CHECK:STDERR:        ·          ┬
    // CHECK:STDERR:        ·          ╰──┤ the prior arms together match every value the pattern can match
    // CHECK:STDERR:        ·             │ [MatchCaseNeverMatchesPriorArms]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     case .Set(_: bool) => { return 3; }
    // CHECK:STDERR:        ·     ┳━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `case` pattern never matches; every value it can match is
    // CHECK:STDERR:        ·        ┃        matched by a prior arm
    // CHECK:STDERR:        ·        ┃        [MatchCaseNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Set(_: bool) => { return 3; }
    case .Unset => { return 4; }
  }
  return -1;
}

// --- fail_bool_union_in_tuple_dead_default.carbon
library "[[@TEST_NAME]]";

fn F(p: (u8, bool)) -> i32 {
  match (p) {
    case (_: u8, true) => { return 1; }
    case (_: u8, false) => { return 2; }
    // CHECK:STDERR:        ╭─┤ fail_bool_union_in_tuple_dead_default.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   match (p) {
    // CHECK:STDERR:        ·          ┬
    // CHECK:STDERR:        ·          ╰──┤ the prior arms together match every value of `(u8, bool)`
    // CHECK:STDERR:        ·             │ [MatchDefaultNeverMatchesPriorArms]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return 3; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return 3; }
  }
  return -1;
}

// --- int_in_tuple_stays_open.carbon
library "[[@TEST_NAME]]";

// An integer position is never covered by constants, so a `default` after
// them stays live, and a later arm with a binding there is useful.
fn F(p: (bool, u8)) -> i32 {
  match (p) {
    case (true, 0) => { return 1; }
    case (false, 0) => { return 2; }
    // CHECK:STDERR:        ╭─┤ int_in_tuple_stays_open.carbon:[[@LINE+6]]:17
    // CHECK:STDERR: ->     │     case (true, n: u8) => { return 3; }
    // CHECK:STDERR:        ·                 ━━┳━━
    // CHECK:STDERR:        ·                   ┗━━┫ warning: binding `n` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case (true, n: u8) => { return 3; }
    default => { return 4; }
  }
  return -1;
}

// --- fail_bool_union_nonexhaustive.carbon
library "[[@TEST_NAME]]";

choice Flag { Set(on: bool), Unset }

// `.Set(false)` is not covered, so the match without `default` is
// diagnosed.
fn F(f: Flag) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_bool_union_nonexhaustive.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   match (f) {
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: `match` on choice `Flag` has no `default` arm and does not cover
  // CHECK:STDERR:        ·      ┃        alternative `.Set`
  // CHECK:STDERR:        ·      ┃        [MatchNonexhaustive]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (f) {
    case .Set(true) => { return 1; }
    case .Unset => { return 2; }
  }
  return -1;
}

// --- fail_bool_constants_against_adapter_nonexhaustive.carbon
library "[[@TEST_NAME]]";

class I { adapt i32; }
impl I as Core.Copy { fn Op(self) -> Self = "primitive_copy"; }
impl bool as Core.EqWith(I) {
  fn Equal(self, other: I) -> bool {
    return (other as i32) == (if self then 1 else 0);
  }
}
choice P { Set(v: I), Unset }

// `true` and `false` matched against `I` through `EqWith` are two values of an
// open domain, so they do not cover `.Set`.
fn F(p: P) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_bool_constants_against_adapter_nonexhaustive.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   match (p) {
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: `match` on choice `P` has no `default` arm and does not cover
  // CHECK:STDERR:        ·      ┃        alternative `.Set`
  // CHECK:STDERR:        ·      ┃        [MatchNonexhaustive]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (p) {
    case .Set(true) => { return 1; }
    case .Set(false) => { return 2; }
    case .Unset => { return 3; }
  }
  return 4;
}

// --- bool_constants_against_adapter_stay_open.carbon
library "[[@TEST_NAME]]";

class I { adapt i32; }
impl I as Core.Copy { fn Op(self) -> Self = "primitive_copy"; }
impl bool as Core.EqWith(I) {
  fn Equal(self, other: I) -> bool {
    return (other as i32) == (if self then 1 else 0);
  }
}
choice P { Set(v: I), Unset }

// A later binding arm and a `default` stay live.
fn F(p: P) -> i32 {
  match (p) {
    case .Set(true) => { return 1; }
    case .Set(false) => { return 2; }
    case .Set(v: I) => { return v as i32; }
    case .Unset => { return 3; }
  }
  return 4;
}

fn G(p: P) -> i32 {
  match (p) {
    case .Set(true) => { return 1; }
    case .Set(false) => { return 2; }
    case .Unset => { return 3; }
    default => { return 5; }
  }
  return 4;
}
