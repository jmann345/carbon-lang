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

// --- holdout.h

// Prefix `++`: the member's implicit object parameter (`P&`) and the free
// function's parameter (`P&`) both bind an lvalue `P` by identity.
struct P {
  auto operator++() -> P&;
};
auto operator++(P&) -> P&;

// Prefix `--`, both `const`, so that a prvalue `Q` binds both equally.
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
  ++p;
}

// --- fail_holdout_ambiguous_dec_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "holdout.h";

fn DecPtr[T: Core.Dec](unused p: T*) {}

fn G() {
  DecPtr(Cpp.CreateQ());
}

// --- fail_holdout_ambiguous_builtin_negate.carbon

library "[[@TEST_NAME]]";

import Cpp library "holdout.h";

fn H(v: Cpp.V) {
  -v;
}
