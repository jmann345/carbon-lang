// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/binary_operator_table_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/binary_operator_table_holdout.carbon

// --- shared_kinds.h

struct UnaryResult {};
struct BinaryResult {};
struct ShiftResult {};
struct BitsResult {};

// One Clang kind, `OO_Minus`, reached from `Core.Negate` (the `switch`) and
// from `Core.SubWith` (the table). The arity picks the overload, and the
// distinct result types show which one was chosen. `operator-=` is a third
// interface, `Core.SubAssignWith`, on the same class.
struct Minus {
  auto operator-() const -> UnaryResult;
  auto operator-(const Minus&) const -> BinaryResult;
  auto operator-=(int) -> Minus&;
};

// Only the unary form, as a member.
struct OnlyUnary {
  auto operator-() const -> UnaryResult;
};

// Only the binary form, as a non-member.
struct OnlyBinary {};
auto operator-(const OnlyBinary&, const OnlyBinary&) -> BinaryResult;

// Shift and bitwise operators beside their compound assignments, and a
// subscript that only the `switch` maps.
struct Bits {
  auto operator<<(int) const -> ShiftResult;
  auto operator>>(int) const -> ShiftResult;
  auto operator<<=(int) -> Bits&;
  auto operator&(const Bits&) const -> BitsResult;
  auto operator&=(const Bits&) -> Bits&;
  auto operator[](int) const -> int;
};

// --- concrete.carbon

library "[[@TEST_NAME]]";

import Cpp library "shared_kinds.h";

fn Neg(m: Cpp.Minus) -> Cpp.UnaryResult { return -m; }
fn Sub(a: Cpp.Minus, b: Cpp.Minus) -> Cpp.BinaryResult { return a - b; }
fn SubAssign(ref m: Cpp.Minus, k: i32) { m -= k; }

fn OnlyUnaryNeg(u: Cpp.OnlyUnary) -> Cpp.UnaryResult { return -u; }
fn OnlyBinarySub(a: Cpp.OnlyBinary, b: Cpp.OnlyBinary) -> Cpp.BinaryResult {
  return a - b;
}

fn Shl(b: Cpp.Bits, k: i32) -> Cpp.ShiftResult { return b << k; }
fn Shr(b: Cpp.Bits, k: i32) -> Cpp.ShiftResult { return b >> k; }
fn ShlAssign(ref b: Cpp.Bits, k: i32) { b <<= k; }
fn And(a: Cpp.Bits, b: Cpp.Bits) -> Cpp.BitsResult { return a & b; }
fn AndAssign(ref a: Cpp.Bits, b: Cpp.Bits) { a &= b; }
fn Index(b: Cpp.Bits, k: i32) -> i32 { return b[k]; }

// --- generic.carbon

library "[[@TEST_NAME]]";

import Cpp library "shared_kinds.h";

fn GenericNeg[
  Result: Core.Destroy,
  T: Core.Destroy & Core.Negate where .Result = Result
](unused r: Result, x: T) {
  -x;
}

fn GenericSub[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.SubWith(U) where .Result = Result
](unused r: Result, x: T, y: U) {
  x - y;
}

fn GenericSubAssign[U: type, T: Core.SubAssignWith(U)](ref x: T, y: U) {
  x -= y;
}

fn Use(m: Cpp.Minus, ref n: Cpp.Minus, k: i32) {
  GenericNeg(Cpp.UnaryResult.UnaryResult(), m);
  GenericSub(Cpp.BinaryResult.BinaryResult(), m, m);
  GenericSubAssign(ref n, k);
}

// --- fail_arity_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp library "shared_kinds.h";

fn F(u: Cpp.OnlyUnary, b: Cpp.OnlyBinary) {
  // CHECK:STDERR:        ╭─┤ fail_arity_mismatch.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   u - u;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.SubWith(Cpp.OnlyUnary)` in
  // CHECK:STDERR:        ·      ┃        type `Cpp.OnlyUnary` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  u - u;
  // CHECK:STDERR:        ╭─┤ fail_arity_mismatch.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   -b;
  // CHECK:STDERR:        ·   ┳━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.Negate` in type
  // CHECK:STDERR:        ·      ┃        `Cpp.OnlyBinary` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  -b;
}
