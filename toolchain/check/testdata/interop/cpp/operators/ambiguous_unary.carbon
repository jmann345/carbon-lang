// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/ambiguous_unary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/ambiguous_unary.carbon

// --- ambiguous.h

// The member's implicit object parameter and the free function's parameter
// bind an `S` operand with identical conversion sequences.
struct S {
  auto operator-() const -> S;
};
auto operator-(const S&) -> S;
auto CreateS() -> S* _Nonnull;

// Only a member operator, so the lookup is not ambiguous.
struct U {
  auto operator-() const -> U;
};
auto CreateU() -> U* _Nonnull;

// An ambiguous `operator-` beside an `operator+` that takes an `int` and is
// not ambiguous.
struct M {
  auto operator-() const -> M;
  auto operator+(int) const -> M;
};
auto operator-(const M&) -> M;
auto CreateM() -> M* _Nonnull;

// --- fail_ambiguous_unary_concrete.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

fn F(s: Cpp.S) {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_concrete.carbon:[[@LINE+17]]:3
  // CHECK:STDERR: ->     │   -s;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: use of overloaded operator '-' is ambiguous (operand type 'const
  // CHECK:STDERR:        ·      ┃        S')
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> S;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator-(const S&) -> S;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  -s;
}

// --- fail_ambiguous_unary_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

fn NegatePtr[T: Core.Negate](unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_witness.carbon:[[@LINE+22]]:26
  // CHECK:STDERR:        │ fn NegatePtr[T: Core.Negate](unused p: T*) {}
  // CHECK:STDERR:        · ──────────────────────┬─────────────────────
  // CHECK:STDERR:        ·                       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegatePtr(Cpp.CreateS());
  // CHECK:STDERR:        ·                          ┳
  // CHECK:STDERR:        ·                          ┗━━┫ error: use of overloaded operator '-' is ambiguous
  // CHECK:STDERR:        ·                             ┃        (operand type 'S')
  // CHECK:STDERR:        ·                             ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> S;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator-(const S&) -> S;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegatePtr(Cpp.CreateS());
}

// --- unambiguous_unary_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

fn NegatePtr[T: Core.Negate](unused p: T*) {}

fn H() {
  NegatePtr(Cpp.CreateU());
}

// --- fail_ambiguous_unary_witness_rewrite.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

// One error, the ambiguity. The `.Result` rewrite is not checked against the
// failed witness, so it is not reported as well.
fn NegatePtrTo[Result: type, T: Core.Negate where .Result = Result](
    unused r: Result*, unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_witness_rewrite.carbon:[[@LINE+23]]:43
  // CHECK:STDERR:        │ fn NegatePtrTo[Result: type, T: Core.Negate where .Result = Result](
  // CHECK:STDERR:        · ─────────────────────────┬──────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegatePtrTo(Cpp.CreateS(), Cpp.CreateS());
  // CHECK:STDERR:        ·                                           ┳
  // CHECK:STDERR:        ·                                           ┗━━┫ error: use of overloaded operator
  // CHECK:STDERR:        ·                                              ┃        '-' is ambiguous (operand
  // CHECK:STDERR:        ·                                              ┃        type 'S')
  // CHECK:STDERR:        ·                                              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> S;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator-(const S&) -> S;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegatePtrTo(Cpp.CreateS(), Cpp.CreateS());
}

// --- fail_ambiguous_unary_witness_equivalent.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

// A rewrite in a `require` of a named constraint is checked as an equivalence.
constraint NegatesTo(R: type) {
  require impls Core.Negate where .Result = R;
}

// One error, the ambiguity, as for a rewrite.
fn NegatePtrVia[Result: type, T: NegatesTo(Result)](
    unused r: Result*, unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_witness_equivalent.carbon:[[@LINE+23]]:44
  // CHECK:STDERR:        │ fn NegatePtrVia[Result: type, T: NegatesTo(Result)](
  // CHECK:STDERR:        · ─────────────────────────┬──────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegatePtrVia(Cpp.CreateS(), Cpp.CreateS());
  // CHECK:STDERR:        ·                                            ┳
  // CHECK:STDERR:        ·                                            ┗━━┫ error: use of overloaded
  // CHECK:STDERR:        ·                                               ┃        operator '-' is ambiguous
  // CHECK:STDERR:        ·                                               ┃        (operand type 'S')
  // CHECK:STDERR:        ·                                               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> S;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator-(const S&) -> S;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegatePtrVia(Cpp.CreateS(), Cpp.CreateS());
}

// --- fail_ambiguous_unary_independent_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

constraint AddsTo(R: type) {
  require impls Core.AddWith(i32) where .Result = R;
}

// Two errors: the ambiguity of `-`, and, independently, the `.Result` of
// `M + i32`, which is `M`, not `U`.
fn NegateAndAddPtr[Result: type, T: Core.Negate & AddsTo(Result)](
    unused r: Result*, unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_independent_mismatch.carbon:[[@LINE+37]]:47
  // CHECK:STDERR:        │ fn NegateAndAddPtr[Result: type, T: Core.Negate & AddsTo(Result)](
  // CHECK:STDERR:        · ─────────────────────────┬────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegateAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
  // CHECK:STDERR:        ·                                               ┳
  // CHECK:STDERR:        ·                                               ┗━━┫ error: use of overloaded
  // CHECK:STDERR:        ·                                                  ┃        operator '-' is
  // CHECK:STDERR:        ·                                                  ┃        ambiguous (operand
  // CHECK:STDERR:        ·                                                  ┃        type 'M')
  // CHECK:STDERR:        ·                                                  ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> M;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ auto operator-(const M&) -> M;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_independent_mismatch.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NegateAndAddPtr[Result: type, T: Core.Negate & AddsTo(Result)](
  // CHECK:STDERR:        · ─────────────────────────┬────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegateAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.M` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Negate & AddsTo(Cpp.U)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegateAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
}

// --- fail_ambiguous_unary_erroneous_equivalence_and_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

constraint NegatesTo(R: type) {
  require impls Core.Negate where .Result = R;
}

// The equivalence from `NegatesTo` reads the failed `-` witness. The rewrite
// on `Core.AddWith(i32)` does not, and fails on its own: `M + i32` is `M`,
// not `U`.
fn NegateViaAndAddPtr[
    Result: type,
    T: NegatesTo(Result) & (Core.AddWith(i32) where .Result = Result)](
    unused r: Result*, unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_erroneous_equivalence_and_mismatch.carbon:[[@LINE+38]]:50
  // CHECK:STDERR:        │ fn NegateViaAndAddPtr[
  // CHECK:STDERR:        · ───────────┬──────────
  // CHECK:STDERR:        ·            ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·               │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegateViaAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
  // CHECK:STDERR:        ·                                                  ┳
  // CHECK:STDERR:        ·                                                  ┗━━┫ error: use of overloaded
  // CHECK:STDERR:        ·                                                     ┃        operator '-' is
  // CHECK:STDERR:        ·                                                     ┃        ambiguous (operand
  // CHECK:STDERR:        ·                                                     ┃        type 'M')
  // CHECK:STDERR:        ·                                                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> M;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ auto operator-(const M&) -> M;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_erroneous_equivalence_and_mismatch.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn NegateViaAndAddPtr[
  // CHECK:STDERR:        · ───────────┬──────────
  // CHECK:STDERR:        ·            ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·               │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegateViaAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.M` into type implementing
  // CHECK:STDERR:        · ┃        `Core.AddWith(i32) & NegatesTo(Cpp.U) where .(Core.AddWith(i32).Result) = Cpp.U`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegateViaAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
}

// --- fail_ambiguous_unary_erroneous_rewrite_and_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

constraint AddsTo(R: type) {
  require impls Core.AddWith(i32) where .Result = R;
}

// The rewrite on `Core.Negate` reads the failed `-` witness. The equivalence
// from `AddsTo` does not, and fails on its own: `M + i32` is `M`, not `U`.
fn NegateToAndAddPtr[
    Result: type,
    T: (Core.Negate where .Result = Result) & AddsTo(Result)](
    unused r: Result*, unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_erroneous_rewrite_and_mismatch.carbon:[[@LINE+37]]:49
  // CHECK:STDERR:        │ fn NegateToAndAddPtr[
  // CHECK:STDERR:        · ──────────┬──────────
  // CHECK:STDERR:        ·           ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·              │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegateToAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
  // CHECK:STDERR:        ·                                                 ┳
  // CHECK:STDERR:        ·                                                 ┗━━┫ error: use of overloaded
  // CHECK:STDERR:        ·                                                    ┃        operator '-' is
  // CHECK:STDERR:        ·                                                    ┃        ambiguous (operand
  // CHECK:STDERR:        ·                                                    ┃        type 'M')
  // CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator-() const -> M;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ auto operator-(const M&) -> M;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_unary_erroneous_rewrite_and_mismatch.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NegateToAndAddPtr[
  // CHECK:STDERR:        · ──────────┬──────────
  // CHECK:STDERR:        ·           ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·              │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegateToAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.M` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Negate & AddsTo(Cpp.U) where .(Core.Negate.Result) = Cpp.U`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegateToAndAddPtr(Cpp.CreateU(), Cpp.CreateM());
}

// --- holdout.h

// Prefix `++`: the member's implicit object parameter (`P&`) and the free
// function's parameter (`P&`) both bind an lvalue `P` by identity.
struct P {
  auto operator++() -> P&;
};
auto operator++(P&) -> P&;

// Prefix `--`, both `const`, so that a `Q` lvalue gets the same added `const`.
struct Q {
  auto operator--() const -> const Q&;
};
auto operator--(const Q&) -> const Q&;
auto CreateQ() -> Q* _Nonnull;

// No user-declared `operator-`; unary minus has only built-in candidates,
// reached through two conversion functions that no candidate ranks apart.
struct V {
  operator int() const;
  operator double() const;
};

// --- fail_holdout_ambiguous_inc_concrete.carbon

library "[[@TEST_NAME]]";

import Cpp library "holdout.h";

fn F() {
  var p: Cpp.P = Cpp.P.P();
  // CHECK:STDERR:        ╭─┤ fail_holdout_ambiguous_inc_concrete.carbon:[[@LINE+16]]:3
  // CHECK:STDERR: ->     │   ++p;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: use of overloaded operator '++' is ambiguous (operand type 'P')
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./holdout.h
  // CHECK:STDERR:        │   auto operator++() -> P&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator++(P&) -> P&;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ++p;
}

// --- fail_holdout_ambiguous_dec_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "holdout.h";

fn DecPtr[T: Core.Dec](unused p: T*) {}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_holdout_ambiguous_dec_witness.carbon:[[@LINE+22]]:23
  // CHECK:STDERR:        │ fn DecPtr[T: Core.Dec](unused p: T*) {}
  // CHECK:STDERR:        · ───────────────────┬──────────────────
  // CHECK:STDERR:        ·                    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                       │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   DecPtr(Cpp.CreateQ());
  // CHECK:STDERR:        ·                       ┳
  // CHECK:STDERR:        ·                       ┗━━┫ error: use of overloaded operator '--' is ambiguous
  // CHECK:STDERR:        ·                          ┃        (operand type 'Q')
  // CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./holdout.h
  // CHECK:STDERR:        │   auto operator--() const -> const Q&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator--(const Q&) -> const Q&;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  DecPtr(Cpp.CreateQ());
}

// --- fail_holdout_ambiguous_builtin_negate.carbon

library "[[@TEST_NAME]]";

import Cpp library "holdout.h";

fn H(v: Cpp.V) {
  // CHECK:STDERR:        ╭─┤ fail_holdout_ambiguous_builtin_negate.carbon:[[@LINE+36]]:3
  // CHECK:STDERR: ->     │   -v;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: use of overloaded operator '-' is ambiguous (operand type 'const
  // CHECK:STDERR:        ·   │  ┃        V')
  // CHECK:STDERR:        ·   │  ┃        [CppInteropParseError]
  // CHECK:STDERR:        ·   ╰────┤ because of ambiguity in conversion of 'const V' to 'float'
  // CHECK:STDERR:        ·   │    │ [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰──────┤ built-in candidate operator-(float) [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰────────┤ built-in candidate operator-(double) [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰──────────┤ built-in candidate operator-(long double) [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰────────────┤ built-in candidate operator-(__float128) [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰──────────────┤ built-in candidate operator-(int) [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰────────────────┤ built-in candidate operator-(long) [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰──────────────────┤ built-in candidate operator-(long long)
  // CHECK:STDERR:        ·   │                  │ [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰────────────────────┤ built-in candidate operator-(__int128)
  // CHECK:STDERR:        ·   │                    │ [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰──────────────────────┤ built-in candidate operator-(unsigned int)
  // CHECK:STDERR:        ·   │                      │ [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰────────────────────────┤ built-in candidate operator-(unsigned long)
  // CHECK:STDERR:        ·   │                        │ [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰──────────────────────────┤ built-in candidate operator-(unsigned long long)
  // CHECK:STDERR:        ·   │                          │ [CppInteropParseNote]
  // CHECK:STDERR:        ·   ╰────────────────────────────┤ built-in candidate operator-(unsigned __int128)
  // CHECK:STDERR:        ·                                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./holdout.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  -v;
}
