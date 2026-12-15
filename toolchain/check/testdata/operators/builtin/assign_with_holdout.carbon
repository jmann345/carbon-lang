// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_with_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_with_holdout.carbon

// --- generic.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// --- symbolic_through_import.carbon

library "[[@TEST_NAME]]";

import library "generic";

fn ViaInt[N: Core.IntLiteral](ref a: Core.Int(N), b: Core.Int(N)) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

fn ViaFloat[N: Core.IntLiteral](ref a: Core.Float(N), b: Core.Float(N)) {
  AssignSame(ref a, b);
}

fn ViaPointer[T: type](ref p: T*, q: T*) {
  AssignSame(ref p, q);
}

fn Use(ref n: i64, m: i64, ref x: f32, y: f32, ref p: bool*, q: bool*) {
  ViaInt(ref n, m);
  ViaFloat(ref x, y);
  ViaPointer(ref p, q);
}

// --- user_impl_beside_implicit_as.carbon

library "[[@TEST_NAME]]";

class Celsius {
  var degrees: i32;
}

impl Celsius as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.degrees; }
}

impl i32 as Core.AssignWith(Celsius) {
  fn Op(ref self, other: Celsius) { self = other.degrees + 1; }
}

fn F(ref n: i32, c: Celsius) {
  //@dump-sem-ir-begin
  n = c;
  //@dump-sem-ir-end
}

fn G[U: Core.ImplicitAs(i32)](ref n: i32, u: U) {
  //@dump-sem-ir-begin
  n = u;
  //@dump-sem-ir-end
}

fn H(ref n: i32, c: Celsius) {
  G(ref n, c);
}

// --- pointer_to_incomplete.carbon

library "[[@TEST_NAME]]";

class Fwd;

fn F(ref p: Fwd*, q: Fwd*) {
  //@dump-sem-ir-begin
  p = q;
  //@dump-sem-ir-end
}

// --- fail_error_operand.carbon

library "[[@TEST_NAME]]";

fn F(ref n: i32, ref p: i32*) {
  n = Undeclared;
  p = n;
}
