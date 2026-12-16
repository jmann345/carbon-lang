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
  -s;
}

// --- fail_ambiguous_unary_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

fn NegatePtr[T: Core.Negate](unused p: T*) {}

fn G() {
  NegatePtr(Cpp.CreateS());
}

// --- unambiguous_unary_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

fn NegatePtr[T: Core.Negate](unused p: T*) {}

fn H() {
  NegatePtr(Cpp.CreateU());
}
