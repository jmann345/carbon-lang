// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/type_based_lookup_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/type_based_lookup_holdout.carbon

// --- ref_qualified.h

struct LvalueResult {};
struct RvalueResult {};
struct ConstResult {};

struct RefQualified {
  auto operator-() & -> LvalueResult;
  auto operator-() && -> RvalueResult;
  auto operator-() const&& -> ConstResult;

  auto operator+(int) & -> LvalueResult;
  auto operator+(int) && -> RvalueResult;
  auto operator+(int) const&& -> ConstResult;
};

// --- ref_qualified_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "ref_qualified.h";

fn Negate[
  Result: Core.Destroy,
  T: Core.Destroy & Core.Negate where .Result = Result
](unused r: Result, x: T) {
  -x;
}

fn AddInt[
  Result: Core.Destroy,
  T: Core.Destroy & Core.AddWith(i32) where .Result = Result
](unused r: Result, x: T, y: i32) {
  x + y;
}

fn Run(x: Cpp.RefQualified) {
  Negate(Cpp.RvalueResult.RvalueResult(), x);
  AddInt(Cpp.RvalueResult.RvalueResult(), x, 1);
}

// --- fail_ref_qualified_witness_result.carbon

library "[[@TEST_NAME]]";

import Cpp library "ref_qualified.h";

fn Negate[
  Result: Core.Destroy,
  T: Core.Destroy & Core.Negate where .Result = Result
](unused r: Result, x: T) {
  -x;
}

fn AddInt[
  Result: Core.Destroy,
  T: Core.Destroy & Core.AddWith(i32) where .Result = Result
](unused r: Result, x: T, y: i32) {
  x + y;
}

fn Run(x: Cpp.RefQualified) {
  Negate(Cpp.ConstResult.ConstResult(), x);
  Negate(Cpp.LvalueResult.LvalueResult(), x);
  AddInt(Cpp.ConstResult.ConstResult(), x, 1);
  AddInt(Cpp.LvalueResult.LvalueResult(), x, 1);
}

// --- ambiguous.h

struct AmbMember {
  auto operator+(const AmbMember&) const -> AmbMember;
};
auto operator+(const AmbMember&, const AmbMember&) -> AmbMember;

// --- fail_ambiguous_binary_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous.h";

fn AddWith[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.AddWith(U) where .Result = Result
](unused r: Result, x: T, y: U) {
  x + y;
}

fn Run(a: Cpp.AmbMember) {
  AddWith(Cpp.AmbMember.AmbMember(), a, a);
}

// --- incomplete.h

class Incomplete;
auto CreateIncomplete() -> Incomplete* _Nonnull;
auto operator-(const Incomplete&) -> int;

// --- fail_incomplete_witness.carbon

library "[[@TEST_NAME]]";

import Cpp library "incomplete.h";

fn NegatePtr[T: Core.Negate](unused p: T*) {}

fn Run() {
  NegatePtr(Cpp.CreateIncomplete());
}
