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

// CHECK:STDERR:        ╭─┤ ref_qualified_witness.carbon:[[@LINE+8]]:1
// CHECK:STDERR: ->     │ fn Run(x: Cpp.RefQualified) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid parameters for `Main.Run` function; expected `()` or
// CHECK:STDERR:        ·    ┃        `(argc: i32, argv: Core.Optional(char*)*)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunParameters]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(x: Cpp.RefQualified) {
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

// CHECK:STDERR:        ╭─┤ fail_ref_qualified_witness_result.carbon:[[@LINE+8]]:1
// CHECK:STDERR: ->     │ fn Run(x: Cpp.RefQualified) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid parameters for `Main.Run` function; expected `()` or
// CHECK:STDERR:        ·    ┃        `(argc: i32, argv: Core.Optional(char*)*)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunParameters]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(x: Cpp.RefQualified) {
  // CHECK:STDERR:        ╭─┤ fail_ref_qualified_witness_result.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn Negate[
  // CHECK:STDERR:        · ─────┬────
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Negate(Cpp.ConstResult.ConstResult(), x);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.RefQualified` into type implementing
  // CHECK:STDERR:        · ┃        `Core.Negate & Core.Destroy where .(Core.Negate.Result) = Cpp.ConstResult`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Negate(Cpp.ConstResult.ConstResult(), x);
  // CHECK:STDERR:        ╭─┤ fail_ref_qualified_witness_result.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn Negate[
  // CHECK:STDERR:        · ─────┬────
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Negate(Cpp.LvalueResult.LvalueResult(), x);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.RefQualified` into type implementing
  // CHECK:STDERR:        · ┃        `Core.Negate & Core.Destroy where .(Core.Negate.Result) = Cpp.LvalueResult`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Negate(Cpp.LvalueResult.LvalueResult(), x);
  // CHECK:STDERR:        ╭─┤ fail_ref_qualified_witness_result.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn AddInt[
  // CHECK:STDERR:        · ─────┬────
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AddInt(Cpp.ConstResult.ConstResult(), x, 1);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.RefQualified` into type implementing
  // CHECK:STDERR:        · ┃        `Core.AddWith(i32) & Core.Destroy where .(Core.AddWith(i32).Result) = Cpp.ConstResult`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AddInt(Cpp.ConstResult.ConstResult(), x, 1);
  // CHECK:STDERR:        ╭─┤ fail_ref_qualified_witness_result.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn AddInt[
  // CHECK:STDERR:        · ─────┬────
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AddInt(Cpp.LvalueResult.LvalueResult(), x, 1);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.RefQualified` into type implementing
  // CHECK:STDERR:        · ┃        `Core.AddWith(i32) & Core.Destroy where .(Core.AddWith(i32).Result) = Cpp.LvalueResult`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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

// CHECK:STDERR:        ╭─┤ fail_ambiguous_binary_witness.carbon:[[@LINE+8]]:1
// CHECK:STDERR: ->     │ fn Run(a: Cpp.AmbMember) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: invalid parameters for `Main.Run` function; expected `()` or
// CHECK:STDERR:        ·    ┃        `(argc: i32, argv: Core.Optional(char*)*)`
// CHECK:STDERR:        ·    ┃        [InvalidMainRunParameters]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(a: Cpp.AmbMember) {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_binary_witness.carbon:[[@LINE+38]]:42
  // CHECK:STDERR:        │ fn AddWith[
  // CHECK:STDERR:        · ─────┬─────
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AddWith(Cpp.AmbMember.AmbMember(), a, a);
  // CHECK:STDERR:        ·                                          ┳
  // CHECK:STDERR:        ·                                          ┗━━┫ error: use of overloaded operator
  // CHECK:STDERR:        ·                                             ┃        '+' is ambiguous (with
  // CHECK:STDERR:        ·                                             ┃        operand types 'AmbMember'
  // CHECK:STDERR:        ·                                             ┃        and 'AmbMember')
  // CHECK:STDERR:        ·                                             ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous.h
  // CHECK:STDERR:        │   auto operator+(const AmbMember&) const -> AmbMember;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ auto operator+(const AmbMember&, const AmbMember&) -> AmbMember;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_binary_witness.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn AddWith[
  // CHECK:STDERR:        · ─────┬─────
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AddWith(Cpp.AmbMember.AmbMember(), a, a);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.AmbMember` into type implementing
  // CHECK:STDERR:        · ┃        `Core.AddWith(Cpp.AmbMember) & Core.Destroy where .(Core.AddWith(Cpp.AmbMember).Result) = Cpp.AmbMember`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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
  // CHECK:STDERR:        ╭─┤ fail_incomplete_witness.carbon:[[@LINE+19]]:3
  // CHECK:STDERR:        │ fn NegatePtr[T: Core.Negate](unused p: T*) {}
  // CHECK:STDERR:        · ──────────────────────┬─────────────────────
  // CHECK:STDERR:        ·                       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NegatePtr(Cpp.CreateIncomplete());
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: looking up a C++ operator with incomplete operand type
  // CHECK:STDERR:        ·      ┃        `Cpp.Incomplete`
  // CHECK:STDERR:        ·      ┃        [IncompleteOperandTypeInCppOperatorLookup]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ╭── included from: fail_incomplete_witness.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./incomplete.h
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NegatePtr(Cpp.CreateIncomplete());
}
