// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/overload/fail_no_match.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/overload/fail_no_match.carbon

// When no member accepts a call, the call is diagnosed with one note per
// member giving the first step of the match test that failed (D-OV-4 step 4).

// --- fail_no_candidate.carbon

library "[[@TEST_NAME]]";

overload fn F(x: i32);
overload fn F(b: bool);

// CHECK:STDERR:        ╭─┤ fail_no_candidate.carbon:[[@LINE+16]]:12
// CHECK:STDERR:        │ overload fn F(x: i32);
// CHECK:STDERR:        · ────────┬─────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn F(b: bool);
// CHECK:STDERR:        · ────────┬──────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Use() { F(1.5); }
// CHECK:STDERR:        ·            ━━━┳━━
// CHECK:STDERR:        ·               ┗━━┫ error: no member of overload set `F` accepts this call
// CHECK:STDERR:        ·                  ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use() { F(1.5); }

// --- fail_arity.carbon

library "[[@TEST_NAME]]";

overload fn F(x: i32);
overload fn F(b: bool);

// CHECK:STDERR:        ╭─┤ fail_arity.carbon:[[@LINE+16]]:12
// CHECK:STDERR:        │ overload fn F(x: i32);
// CHECK:STDERR:        · ───────────┬──────────
// CHECK:STDERR:        ·            ╰──┤ candidate takes a different number of arguments
// CHECK:STDERR:        ·               │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn F(b: bool);
// CHECK:STDERR:        · ───────────┬───────────
// CHECK:STDERR:        ·            ╰──┤ candidate takes a different number of arguments
// CHECK:STDERR:        ·               │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Use() { F(1, 2); }
// CHECK:STDERR:        ·            ━━━┳━━━
// CHECK:STDERR:        ·               ┗━━┫ error: no member of overload set `F` accepts this call
// CHECK:STDERR:        ·                  ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use() { F(1, 2); }

// --- fail_error_arg.carbon

library "[[@TEST_NAME]]";

overload fn F(x: i32);
overload fn F(b: bool);

// An erroneous argument is diagnosed where it arises; the call stays silent.
// CHECK:STDERR:        ╭─┤ fail_error_arg.carbon:[[@LINE+22]]:14
// CHECK:STDERR: ->     │ fn Use() { F(undeclared); }
// CHECK:STDERR:        ·              ━━━━━┳━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: name `undeclared` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_error_arg.carbon:[[@LINE+16]]:12
// CHECK:STDERR:        │ overload fn F(x: i32);
// CHECK:STDERR:        · ────────┬─────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn F(b: bool);
// CHECK:STDERR:        · ────────┬──────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Use() { F(undeclared); }
// CHECK:STDERR:        ·            ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: no member of overload set `F` accepts this call
// CHECK:STDERR:        ·                     ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use() { F(undeclared); }

// --- fail_call_from_generic_no_match.carbon

library "[[@TEST_NAME]]";

overload fn F(unused x: i32) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// An unconstrained `T` has no `ImplicitAs` impl to any parameter type, so the
// call is diagnosed once, at the definition.
// CHECK:STDERR:        ╭─┤ fail_call_from_generic_no_match.carbon:[[@LINE+17]]:39
// CHECK:STDERR:        │ overload fn F(unused x: i32) -> i32 { return 1; }
// CHECK:STDERR:        · ────────┬────────────────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn F(unused b: bool) -> i32 { return 2; }
// CHECK:STDERR:        · ────────┬─────────────────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Gen[T: type](x: T) -> i32 { return F(x); }
// CHECK:STDERR:        ·                                       ┳━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: no member of overload set `F`
// CHECK:STDERR:        ·                                          ┃        accepts this call
// CHECK:STDERR:        ·                                          ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Gen[T: type](x: T) -> i32 { return F(x); }

// --- fail_value.carbon

library "[[@TEST_NAME]]";

abstract class Abstract { var n: i32; }

overload fn F(x: (i8, i8), y: f32);
overload fn G(x: u8);
overload fn G(x: Abstract);

// The value of an argument can be what rejects a member.
// CHECK:STDERR:        ╭─┤ fail_value.carbon:[[@LINE+13]]:17
// CHECK:STDERR:        │ overload fn F(x: (i8, i8), y: f32);
// CHECK:STDERR:        · ┬──────────────────────────────────
// CHECK:STDERR:        · ╰──┤ candidate has a parameter its argument cannot implicitly convert to:
// CHECK:STDERR:        ·    │ integer value 300 too large for type `i8`
// CHECK:STDERR:        ·    │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseTuple() { F((300, 1), 1.0); }
// CHECK:STDERR:        ·                 ━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: no member of overload set `F` accepts this call
// CHECK:STDERR:        ·                         ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseTuple() { F((300, 1), 1.0); }
// CHECK:STDERR:        ╭─┤ fail_value.carbon:[[@LINE+13]]:17
// CHECK:STDERR:        │ overload fn F(x: (i8, i8), y: f32);
// CHECK:STDERR:        · ┬──────────────────────────────────
// CHECK:STDERR:        · ╰──┤ candidate has a parameter its argument cannot implicitly convert to: value
// CHECK:STDERR:        ·    │ 10*10^299 too large for floating-point type `f32`
// CHECK:STDERR:        ·    │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseFloat() { F((3, 1), 1.0e300); }
// CHECK:STDERR:        ·                 ━━━━━┳━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: no member of overload set `F` accepts this call
// CHECK:STDERR:        ·                         ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseFloat() { F((3, 1), 1.0e300); }
// CHECK:STDERR:        ╭─┤ fail_value.carbon:[[@LINE+17]]:15
// CHECK:STDERR:        │ overload fn G(x: u8);
// CHECK:STDERR:        · ┬────────────────────
// CHECK:STDERR:        · ╰──┤ candidate has a parameter its argument cannot implicitly convert to:
// CHECK:STDERR:        ·    │ negative integer value -1 converted to unsigned type `u8`
// CHECK:STDERR:        ·    │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn G(x: Abstract);
// CHECK:STDERR:        · ────────┬──────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseInt() { G(-1); }
// CHECK:STDERR:        ·               ━━┳━━
// CHECK:STDERR:        ·                 ┗━━┫ error: no member of overload set `G` accepts this call
// CHECK:STDERR:        ·                    ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseInt() { G(-1); }
// CHECK:STDERR:        ╭─┤ fail_value.carbon:[[@LINE+17]]:20
// CHECK:STDERR:        │ overload fn G(x: u8);
// CHECK:STDERR:        · ────────┬────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn G(x: Abstract);
// CHECK:STDERR:        · ┬──────────────────────────
// CHECK:STDERR:        · ╰──┤ candidate has a parameter its argument cannot implicitly convert to:
// CHECK:STDERR:        ·    │ initialization of abstract class `Abstract`
// CHECK:STDERR:        ·    │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseAbstract() { G({.n = 1}); }
// CHECK:STDERR:        ·                    ━━┳━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: no member of overload set `G` accepts this call
// CHECK:STDERR:        ·                         ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseAbstract() { G({.n = 1}); }

// --- fail_error_in_conversion.carbon

library "[[@TEST_NAME]]";

class Target {}

class Size(N: Core.IntLiteral) {}
impl forall [N: Core.IntLiteral] Size(N) as Core.ImplicitAs(Target) {
  eval fn Convert(unused self) -> Target {
    // CHECK:STDERR:        ╭─┤ fail_error_in_conversion.carbon:[[@LINE+12]]:24
    // CHECK:STDERR: ->     │     let unused n: i8 = N;
    // CHECK:STDERR:        ·                        ┳
    // CHECK:STDERR:        ·                        ┗━━┫ error: integer value 300 too large for type `i8`
    // CHECK:STDERR:        ·                           ┃        [IntTooLargeForType]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │   F({} as Size(300));
    // CHECK:STDERR:        ·     ───────┬───────
    // CHECK:STDERR:        ·            ╰──┤ in monomorphization of `Convert(300)` here
    // CHECK:STDERR:        ·               │ [ResolvingSpecificHere]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    let unused n: i8 = N;
    return {};
  }
}
overload fn F(x: Target);
overload fn F(x: Size(300));

class Source { var n: i32; }
fn NotEval(n: i32) -> i32 { return n; }
impl Source as Core.ImplicitAs(Target) {
  eval fn Convert(unused self) -> Target {
    // CHECK:STDERR:        ╭─┤ fail_error_in_conversion.carbon:[[@LINE+22]]:5
    // CHECK:STDERR: ->     │     NotEval(1);
    // CHECK:STDERR:        ·     ━━━━━┳━━━━
    // CHECK:STDERR:        ·          ┗━━┫ error: expression is runtime; expected constant
    // CHECK:STDERR:        ·             ┃        [EvalRequiresConstantValue]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │   G({.n = 1} as Source);
    // CHECK:STDERR:        ·     ─────────┬────────
    // CHECK:STDERR:        ·              ╰──┤ in call to Convert here [InCallToEvalFn]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_error_in_conversion.carbon:[[@LINE+11]]:5
    // CHECK:STDERR: ->     │     NotEval(1);
    // CHECK:STDERR:        ·     ━━━━━┳━━━━
    // CHECK:STDERR:        ·          ┗━━┫ error: expression is runtime; expected constant
    // CHECK:STDERR:        ·             ┃        [EvalRequiresConstantValue]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │   H({.n = 2} as Source);
    // CHECK:STDERR:        ·     ─────────┬────────
    // CHECK:STDERR:        ·              ╰──┤ in call to Convert here [InCallToEvalFn]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    NotEval(1);
    return {};
  }
}
overload fn G(x: Target);
overload fn G(x: Source);
overload fn H(x: Target);

// Overload resolution is the first to need these conversions. An error in the
// function itself, in a specific of it or when it can't be evaluated, is not a
// reason to skip the member without an error. It is reported once, and nothing
// else is said about the call.
fn Use() {
  F({} as Size(300));
  G({.n = 1} as Source);
  H({.n = 2} as Source);
}

class Incomplete;
overload fn J(x: Target);
overload fn J(x: i32);

// The same for an error in an `impl` lookup.
fn UseIncomplete(i: Incomplete*) {
  // CHECK:STDERR:        ╭─┤ fail_error_in_conversion.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ─────┬────
  // CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   J(*i);
  // CHECK:STDERR:        ·     ━┳
  // CHECK:STDERR:        ·      ┗━━┫ error: built-in conversion from incomplete type `Incomplete`
  // CHECK:STDERR:        ·         ┃        [IncompleteTypeInBuiltinConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  J(*i);
}
