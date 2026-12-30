// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_dead_default.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_dead_default.carbon

// Dead `default` arms (W-078a choice/bool lanes; W-078b integer/tuple
// lanes): a `default` whose unguarded prior arms already cover every
// scrutinee value can never match — "in a `match` statement, this happens
// if a pattern or `default` cannot match because all cases it could cover
// are handled by prior cases [...] or a prior `default`"
// (docs/design/pattern_matching.md,
// "Refutability, overlap, usefulness, and exhaustiveness"; the design
// annotates the shape "Error: unreachable."). The error is at the
// `default` keyword, with a note at the single covering prior arm
// (`MatchDefaultNeverMatchesPriorArm`) or — when only the UNION of prior
// arms covers, which only the closed choice/bool domains support — one
// statement-level note naming the scrutinee's type
// (`MatchDefaultNeverMatchesFullCoverage`). On an integer or tuple
// scrutinee only an unguarded irrefutable prior arm covers, so the note
// is always the prior-arm one there. Guarded `default` arms are
// checked alike: the arm under test's own guard is assumed true. The
// negative pins — guarded priors never cover, prior error arms suppress
// — are in usefulness_no_false_positive.carbon.

// --- fail_choice_full_coverage.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

// Every alternative is covered by an unguarded arm, so the `default` can
// never be taken (exhaustive_choice.carbon's former with_default shape).
fn Classify(f: Flag) -> i32 {
  match (f) {
    case .Off => { return 0; }
    case .On => { return 1; }
    // CHECK:STDERR:        ╭─┤ fail_choice_full_coverage.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   match (f) {
    // CHECK:STDERR:        ·          ┬
    // CHECK:STDERR:        ·          ╰──┤ all alternatives of `Flag` are matched by prior arms
    // CHECK:STDERR:        ·             │ [MatchDefaultNeverMatchesFullCoverage]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return -1; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return -1; }
  }
  return -2;
}

// --- fail_choice_after_irrefutable.carbon
library "[[@TEST_NAME]]";

choice Signal {
  Go(speed: i32),
  Stop,
  Wait
}

// An unguarded irrefutable prior arm covers every value, so the single
// covering arm wins the note.
fn F(s: Signal) -> Signal {
  match (s) {
    case c: Signal => { return c; }
    // CHECK:STDERR:        ╭─┤ fail_choice_after_irrefutable.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case c: Signal => { return c; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return s; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return s; }
  }
  return s;
}

// --- fail_bool_full_coverage.carbon
library "[[@TEST_NAME]]";

// Both bool values covered: the note reads "all alternatives of `bool`",
// the design's bool-as-choice rule.
fn F(b: bool) -> i32 {
  match (b) {
    case false => { return 0; }
    case true => { return 1; }
    // CHECK:STDERR:        ╭─┤ fail_bool_full_coverage.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   match (b) {
    // CHECK:STDERR:        ·          ┬
    // CHECK:STDERR:        ·          ╰──┤ all alternatives of `bool` are matched by prior arms
    // CHECK:STDERR:        ·             │ [MatchDefaultNeverMatchesFullCoverage]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return -1; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return -1; }
  }
  return -2;
}

// --- fail_bool_after_irrefutable.carbon
library "[[@TEST_NAME]]";

// The irrefutable-prior lane on a bool scrutinee.
fn F(b: bool) -> i32 {
  match (b) {
    case b2: bool => { if (b2) { return 1; } return 0; }
    // CHECK:STDERR:        ╭─┤ fail_bool_after_irrefutable.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case b2: bool => { if (b2) { return 1; } return 0; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return -1; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return -1; }
  }
  return -2;
}

// --- fail_trailing_guarded_default.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
choice Flag {
  Off,
  On
}

// A choice fully covered by unguarded case arms with a TRAILING guarded
// `default`: the arm is dead — its own guard is assumed true, and no
// value reaches its test — and diagnose-and-proceed still emits full
// SemIR, so this subfile keeps the guarded `default`'s CFG pin when no
// arm follows it: the guard-failure edge branches to the match
// statement's top empty else block, converging with the other arms
// (moved from guarded_default.carbon's trailing_guarded_default subfile).
fn Classify(f: Flag, x: i32) -> i32 {
  match (f) {
    case .Off => { return 0; }
    case .On => { return 1; }
    // CHECK:STDERR:        ╭─┤ fail_trailing_guarded_default.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   match (f) {
    // CHECK:STDERR:        ·          ┬
    // CHECK:STDERR:        ·          ╰──┤ all alternatives of `Flag` are matched by prior arms
    // CHECK:STDERR:        ·             │ [MatchDefaultNeverMatchesFullCoverage]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default if (x > 0) => { return 2; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default if (x > 0) => { return 2; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- fail_guarded_default_after_irrefutable.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

// A guarded `default` after an irrefutable prior arm is equally dead: the
// guard only runs when control reaches the arm, and no value does.
fn F(f: Flag, g: bool) -> Flag {
  match (f) {
    case c: Flag => { return c; }
    // CHECK:STDERR:        ╭─┤ fail_guarded_default_after_irrefutable.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case c: Flag => { return c; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default if (g) => { return f; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default if (g) => { return f; }
  }
  return f;
}

// --- fail_bool_guarded_default.carbon
library "[[@TEST_NAME]]";

// The dead guarded `default` on a bool scrutinee, through the value
// union.
fn F(b: bool, g: bool) -> i32 {
  match (b) {
    case true => { return 1; }
    case false => { return 0; }
    // CHECK:STDERR:        ╭─┤ fail_bool_guarded_default.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   match (b) {
    // CHECK:STDERR:        ·          ┬
    // CHECK:STDERR:        ·          ╰──┤ all alternatives of `bool` are matched by prior arms
    // CHECK:STDERR:        ·             │ [MatchDefaultNeverMatchesFullCoverage]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default if (g) => { return -1; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default if (g) => { return -1; }
  }
  return -2;
}

// --- fail_bind_error_arm_prior.carbon
library "[[@TEST_NAME]]";

// The bind-pass-error carve-out (W-066 plan §1.8): `case n: i32` on a
// bool scrutinee errors only in the BIND pass — it reaches the coverage
// recording with a non-error pattern and IS recorded as covering (a
// `Wildcard` key), and `has_error_arm` stays false — so the `default`
// after it IS diagnosed, STACKING on the arm's conversion error: the
// same documented behavior as fail_case_after_bind_error_arm.carbon.
fn F(b: bool) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_bind_error_arm_prior.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   match (b) {
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot implicitly convert expression of type `bool` to
  // CHECK:STDERR:        ·             ┃        `i32`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (b) {
    case n: i32 => { return n; }
    // CHECK:STDERR:        ╭─┤ fail_bind_error_arm_prior.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case n: i32 => { return n; }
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

// --- fail_int_after_irrefutable.carbon
library "[[@TEST_NAME]]";

// The integer lane (W-078b): an unguarded irrefutable binding arm covers
// every value, so the `default` after it is dead — the design's own
// dead-`default` example shape (docs/design/pattern_matching.md).
fn F(x: i32) -> i32 {
  match (x) {
    case n: i32 => { return n; }
    // CHECK:STDERR:        ╭─┤ fail_int_after_irrefutable.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case n: i32 => { return n; }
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

// --- fail_int_after_var_binding.carbon
library "[[@TEST_NAME]]";

// An irrefutable `var` root covers like a value binding root.
fn F(x: i32) -> i32 {
  match (x) {
    case var a: i32 => { a = a + 1; return a; }
    // CHECK:STDERR:        ╭─┤ fail_int_after_var_binding.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case var a: i32 => { a = a + 1; return a; }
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

// --- fail_int_mid_constants.carbon
library "[[@TEST_NAME]]";

// Constant priors cover nothing on an open domain: the note lands on the
// BINDING arm, not on `case 5`.
fn F(x: i32) -> i32 {
  match (x) {
    case 5 => { return 1; }
    case n: i32 => { return n; }
    // CHECK:STDERR:        ╭─┤ fail_int_mid_constants.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case n: i32 => { return n; }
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

// --- fail_int_guarded_default_after_irrefutable.carbon
library "[[@TEST_NAME]]";

// A guarded `default` after an irrefutable integer prior is equally dead:
// its own guard is assumed true, and no value reaches its test.
fn F(x: i32, g: bool) -> i32 {
  match (x) {
    case n: i32 => { return n; }
    // CHECK:STDERR:        ╭─┤ fail_int_guarded_default_after_irrefutable.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case n: i32 => { return n; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default if (g) => { return 0; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default if (g) => { return 0; }
  }
  return -1;
}

// --- fail_tuple_after_all_binding.carbon
library "[[@TEST_NAME]]";

// The tuple lane: an all-binding tuple root keys as the same synthetic
// `{Wildcard}` a binding root does, so it subsumes `default`.
fn F(p: (i32, i32)) -> i32 {
  match (p) {
    case (a: i32, b: i32) => { return a + b; }
    // CHECK:STDERR:        ╭─┤ fail_tuple_after_all_binding.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case (a: i32, b: i32) => { return a + b; }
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

// --- fail_int_bind_error_arm_prior.carbon
library "[[@TEST_NAME]]";

// The bind-pass-error carve-out (W-066 plan §1.8) on the integer lane:
// `case b: bool` on an i32 scrutinee errors only in the BIND pass — it is
// recorded as covering and `has_error_arm` stays false — so the `default`
// after it IS diagnosed, stacking on the arm's conversion error (the
// integer mirror of fail_bind_error_arm_prior above).
fn F(x: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_int_bind_error_arm_prior.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   match (x) {
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot implicitly convert expression of type `i32` to
  // CHECK:STDERR:        ·             ┃        `bool`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (x) {
    case b: bool => { if (b) { return 1; } return 2; }
    // CHECK:STDERR:        ╭─┤ fail_int_bind_error_arm_prior.carbon:[[@LINE+13]]:5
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

// --- fail_struct_after_all_binding.carbon
library "[[@TEST_NAME]]";

// The struct lane (W-077): an all-binding struct root keys as the same
// synthetic `{Wildcard}` a binding root does, so it subsumes `default`.
fn F(p: {.a: i32, .b: i32}) -> i32 {
  match (p) {
    case {a: i32, b: i32} => { return a + b; }
    // CHECK:STDERR:        ╭─┤ fail_struct_after_all_binding.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case {a: i32, b: i32} => { return a + b; }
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

// --- fail_struct_after_subset_binding.carbon
library "[[@TEST_NAME]]";

// A subset+`_` all-binding struct arm is just as irrefutable — the
// omitted field is discarded, the named one binds — so it also keys
// `{Wildcard}` and kills the `default`.
fn F(p: {.a: i32, .b: i32}) -> i32 {
  match (p) {
    case {a: i32, _} => { return a; }
    // CHECK:STDERR:        ╭─┤ fail_struct_after_subset_binding.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │     case {a: i32, _} => { return a; }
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

// CHECK:STDOUT: --- fail_trailing_guarded_default.carbon = $fail_trailing_guarded_default
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Flag: type = class_type @Flag [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %complete_type.bbb: <witness> = complete_type_witness %struct_type.discriminant [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %struct.d67: %struct_type.discriminant = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.dff: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.facet.47c: %Copy.type = facet_value %u1, (%Copy.impl_witness.dff) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.333: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.47c) [concrete]
// CHECK:STDOUT:   %.b74: type = fn_type_with_self_type %Copy.WithSelf.Op.type.333, %Copy.facet.47c [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.116: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.028: %UInt.as.Copy.impl.Op.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound.23e: <bound method> = bound_method %int_0.97a, %UInt.as.Copy.impl.Op.028 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.028, @UInt.as.Copy.impl.Op(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ab1: <bound method> = bound_method %int_0.97a, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Flag.val.865: %Flag = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %.175: ref %Flag = temporary invalid, %Flag.val.865 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct.d56: %struct_type.discriminant = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound.a42: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.028 [concrete]
// CHECK:STDOUT:   %bound_method.357: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Flag.val.df6: %Flag = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %.e9a: ref %Flag = temporary invalid, %Flag.val.df6 [concrete]
// CHECK:STDOUT:   %pattern_type.5bc: type = pattern_type %Flag [concrete]
// CHECK:STDOUT:   %f.param_patt: %pattern_type.5bc = value_param_pattern [concrete]
// CHECK:STDOUT:   %f.patt: %pattern_type.5bc = wrapper_binding_pattern f, %f.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Classify.type: type = fn_type @Classify [concrete]
// CHECK:STDOUT:   %Classify: %Classify.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.d71: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.1: %Int.as.OrderedWith.impl.Greater.type.7167b7.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.2: %Int.as.OrderedWith.impl.Greater.type.7167b7.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.impl_witness.42d: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.435, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.802: %OrderedWith.type.d71 = facet_value %i32, (%OrderedWith.impl_witness.42d) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.63f: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.802) [concrete]
// CHECK:STDOUT:   %.67e: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.63f, %OrderedWith.facet.802 [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.1: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.2: %Int.as.OrderedWith.impl.Greater.type.812bb6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.bc4c = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.43b: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.7167b7.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.1)]
// CHECK:STDOUT:   %Core.import_ref.61a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.435 = impl_witness_table (%Core.import_ref.6b0, %Core.import_ref.bc4c, %Core.import_ref.43b, %Core.import_ref.61a), @Int.as.OrderedWith.impl.e36 [concrete]
// CHECK:STDOUT:   %Core.Greater.598: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.7167b7.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.2)]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Flag.decl: type = class_decl @Flag [concrete = constants.%Flag] {} {}
// CHECK:STDOUT:   %Classify.decl: %Classify.type = fn_decl @Classify [concrete = constants.%Classify] {
// CHECK:STDOUT:     %f.param_patt: %pattern_type.5bc = value_param_pattern [concrete = constants.%f.param_patt]
// CHECK:STDOUT:     %f.patt: %pattern_type.5bc = wrapper_binding_pattern f, %f.param_patt [concrete = constants.%f.patt]
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.0f7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc16_33 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc16_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16: Core.Form = init_form %i32.loc16_33 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %f.param: %Flag = value_param call_param0
// CHECK:STDOUT:     %Flag.ref: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:     %f: %Flag = wrapper_binding f, %f.param
// CHECK:STDOUT:     %x.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32.loc16_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Flag {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant [concrete = constants.%complete_type.bbb]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc5_6.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc5_6.1: <bound method> = bound_method %int_0, %impl.elem0.loc5_6.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc5_6.1: <specific function> = specific_function %impl.elem0.loc5_6.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc5_6.2: <bound method> = bound_method %int_0, %specific_fn.loc5_6.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5: init %u1 = call %bound_method.loc5_6.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc5_6.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc5_6.2: %u1 = converted %int_0, %.loc5_6.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc5_6.3: %struct_type.discriminant = struct_literal (%.loc5_6.2) [concrete = constants.%struct.d67]
// CHECK:STDOUT:   %impl.elem0.loc5_6.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:   %bound_method.loc5_6.3: <bound method> = bound_method %.loc5_6.2, %impl.elem0.loc5_6.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.23e]
// CHECK:STDOUT:   %specific_fn.loc5_6.2: <specific function> = specific_function %impl.elem0.loc5_6.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_6.4: <bound method> = bound_method %.loc5_6.2, %specific_fn.loc5_6.2 [concrete = constants.%bound_method.ab1]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc5: init %u1 = call %bound_method.loc5_6.4(%.loc5_6.2) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc5_6.4: ref %Flag = temporary_storage
// CHECK:STDOUT:   %.loc5_6.5: ref %u1 = class_element_access %.loc5_6.4, element0
// CHECK:STDOUT:   %.loc5_6.6: init %u1 to %.loc5_6.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc5 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc5_6.7: init %Flag to %.loc5_6.4 = class_init (%.loc5_6.6) [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %.loc5_6.8: init %Flag = converted %.loc5_6.3, %.loc5_6.7 [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %.loc5_6.9: ref %Flag = temporary %.loc5_6.4, %.loc5_6.8 [concrete = constants.%.175]
// CHECK:STDOUT:   %.loc5_6.10: %Flag = acquire_value %.loc5_6.9 [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %Off: %Flag = alias_binding Off, %.loc5_6.10 [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc7_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc7_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc7_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc7_1.1: <specific function> = specific_function %impl.elem0.loc7_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc7_1.2: <bound method> = bound_method %int_1, %specific_fn.loc7_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7: init %u1 = call %bound_method.loc7_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc7_1.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc7_1.2: %u1 = converted %int_1, %.loc7_1.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc7_1.3: %struct_type.discriminant = struct_literal (%.loc7_1.2) [concrete = constants.%struct.d56]
// CHECK:STDOUT:   %impl.elem0.loc7_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:   %bound_method.loc7_1.3: <bound method> = bound_method %.loc7_1.2, %impl.elem0.loc7_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound.a42]
// CHECK:STDOUT:   %specific_fn.loc7_1.2: <specific function> = specific_function %impl.elem0.loc7_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_1.4: <bound method> = bound_method %.loc7_1.2, %specific_fn.loc7_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call.loc7: init %u1 = call %bound_method.loc7_1.4(%.loc7_1.2) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc7_1.4: ref %Flag = temporary_storage
// CHECK:STDOUT:   %.loc7_1.5: ref %u1 = class_element_access %.loc7_1.4, element0
// CHECK:STDOUT:   %.loc7_1.6: init %u1 to %.loc7_1.5 = in_place_init %UInt.as.Copy.impl.Op.call.loc7 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc7_1.7: init %Flag to %.loc7_1.4 = class_init (%.loc7_1.6) [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   %.loc7_1.8: init %Flag = converted %.loc7_1.3, %.loc7_1.7 [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   %.loc7_1.9: ref %Flag = temporary %.loc7_1.4, %.loc7_1.8 [concrete = constants.%.e9a]
// CHECK:STDOUT:   %.loc7_1.10: %Flag = acquire_value %.loc7_1.9 [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   %On: %Flag = alias_binding On, %.loc7_1.10 [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Flag
// CHECK:STDOUT:   .Off = %Off
// CHECK:STDOUT:   .On = %On
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Classify(%f.param: %Flag, %x.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref: %Flag = name_ref f, %f
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc18: %pattern_type.5bc = expr_pattern %Off.ref [concrete] in {
// CHECK:STDOUT:       %Off.ref: %Flag = name_ref Off, @Flag.%Off [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Off.ref: %Flag = name_ref Off, @Flag.%Off [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %int_0.loc18_15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_15.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc18_15.1: <bound method> = bound_method %int_0.loc18_15, %impl.elem0.loc18_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc18_15.1: <specific function> = specific_function %impl.elem0.loc18_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc18_15.2: <bound method> = bound_method %int_0.loc18_15, %specific_fn.loc18_15.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_15: init %u1 = call %bound_method.loc18_15.2(%int_0.loc18_15) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_15.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_15 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_15.2: %u1 = converted %int_0.loc18_15, %.loc18_15.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_15.3: ref %u1 = class_element_access %f.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc18_15.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc18_15.3: <bound method> = bound_method %.loc18_15.2, %impl.elem0.loc18_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc18_15.2: <specific function> = specific_function %impl.elem0.loc18_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc18_15.4: <bound method> = bound_method %.loc18_15.2, %specific_fn.loc18_15.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc18_15.4: %u1 = acquire_value %.loc18_15.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_15.4(%.loc18_15.2, %.loc18_15.4)
// CHECK:STDOUT:   %.loc18_15.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:   %.loc18_15.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc18, %.loc18_15.5
// CHECK:STDOUT:   if %.loc18_15.6 br !match.case.then.loc18 else br !match.case.else.loc18
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc18:
// CHECK:STDOUT:   %int_0.loc18_27: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_28: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc18_28.1: <bound method> = bound_method %int_0.loc18_27, %impl.elem0.loc18_28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc18_28: <specific function> = specific_function %impl.elem0.loc18_28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc18_28.2: <bound method> = bound_method %int_0.loc18_27, %specific_fn.loc18_28 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_28: init %i32 = call %bound_method.loc18_28.2(%int_0.loc18_27) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc18_28: init %i32 = converted %int_0.loc18_27, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_28 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc18_28
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc18:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc19: %pattern_type.5bc = expr_pattern %On.ref [concrete] in {
// CHECK:STDOUT:       %On.ref: %Flag = name_ref On, @Flag.%On [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %On.ref: %Flag = name_ref On, @Flag.%On [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   %int_1.loc19_14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc19_14.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc19_14.1: <bound method> = bound_method %int_1.loc19_14, %impl.elem0.loc19_14.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc19_14.1: <specific function> = specific_function %impl.elem0.loc19_14.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc19_14.2: <bound method> = bound_method %int_1.loc19_14, %specific_fn.loc19_14.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_14: init %u1 = call %bound_method.loc19_14.2(%int_1.loc19_14) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc19_14.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_14 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc19_14.2: %u1 = converted %int_1.loc19_14, %.loc19_14.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc19_14.3: ref %u1 = class_element_access %f.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc19_14.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc19_14.3: <bound method> = bound_method %.loc19_14.2, %impl.elem0.loc19_14.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc19_14.2: <specific function> = specific_function %impl.elem0.loc19_14.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc19_14.4: <bound method> = bound_method %.loc19_14.2, %specific_fn.loc19_14.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc19_14.4: %u1 = acquire_value %.loc19_14.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19: init bool = call %bound_method.loc19_14.4(%.loc19_14.2, %.loc19_14.4)
// CHECK:STDOUT:   %.loc19_14.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc19
// CHECK:STDOUT:   %.loc19_14.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc19, %.loc19_14.5
// CHECK:STDOUT:   if %.loc19_14.6 br !match.case.then.loc19 else br !match.case.else.loc19
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc19:
// CHECK:STDOUT:   %int_1.loc19_26: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc19_27: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc19_27.1: <bound method> = bound_method %int_1.loc19_26, %impl.elem0.loc19_27 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc19_27: <specific function> = specific_function %impl.elem0.loc19_27, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc19_27.2: <bound method> = bound_method %int_1.loc19_26, %specific_fn.loc19_27 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_27: init %i32 = call %bound_method.loc19_27.2(%int_1.loc19_26) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc19_27: init %i32 = converted %int_1.loc19_26, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_27 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc19_27
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc19:
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !match.default.then.loc33_24.1 else br !match.default.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.then.loc33_24.1:
// CHECK:STDOUT:   %.loc33_19.1: bool = splice_block %.loc33_19.4 {
// CHECK:STDOUT:     %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:     %int_0.loc33: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem2: %.67e = impl_witness_access constants.%OrderedWith.impl_witness.42d, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.2]
// CHECK:STDOUT:     %bound_method.loc33_19.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc33_19: <specific function> = specific_function %impl.elem2, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1]
// CHECK:STDOUT:     %bound_method.loc33_19.2: <bound method> = bound_method %x.ref, %specific_fn.loc33_19
// CHECK:STDOUT:     %.loc33_19.2: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = specific_constant imports.%Core.Greater.598, @Int.as.OrderedWith.impl.e36(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:     %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = name_ref Greater, %.loc33_19.2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %x.ref, %Greater.ref
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2]
// CHECK:STDOUT:     %bound_method.loc33_19.3: <bound method> = bound_method %x.ref, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:     %impl.elem0.loc33_21: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc33_21.1: <bound method> = bound_method %int_0.loc33, %impl.elem0.loc33_21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:     %specific_fn.loc33_21: <specific function> = specific_function %impl.elem0.loc33_21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc33_21.2: <bound method> = bound_method %int_0.loc33, %specific_fn.loc33_21 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_21: init %i32 = call %bound_method.loc33_21.2(%int_0.loc33) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc33_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_21 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc33_21.2: %i32 = converted %int_0.loc33, %.loc33_21.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc33_19.3(%x.ref, %.loc33_21.2)
// CHECK:STDOUT:     %.loc33_19.3: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:     %.loc33_19.4: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc33_19.3
// CHECK:STDOUT:   }
// CHECK:STDOUT:   if %.loc33_19.1 br !match.default.then.loc33_24.2 else br !match.default.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.then.loc33_24.2:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc33_37: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc33_37.1: <bound method> = bound_method %int_2, %impl.elem0.loc33_37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc33_37: <specific function> = specific_function %impl.elem0.loc33_37, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc33_37.2: <bound method> = bound_method %int_2, %specific_fn.loc33_37 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_37: init %i32 = call %bound_method.loc33_37.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc33_37: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_37 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   return %.loc33_37
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.else:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc35: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc35_10: <bound method> = bound_method %int_1.loc35, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc35_10(%int_1.loc35) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc35_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc35: <specific function> = specific_function %impl.elem0.loc35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc35_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc35 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc35_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc35_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc35_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35: init %i32 = call %bound_method.loc35_12.2(%.loc35_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc35_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc35_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_15.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_15.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_15.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_21.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_21.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
