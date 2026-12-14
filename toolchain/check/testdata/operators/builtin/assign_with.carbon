// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_with.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_with.carbon

// The built-in integer and floating-point types, `bool` and pointer types
// implement `Core.AssignWith(U)` for themselves and for each `U` that
// implements `Core.ImplicitAs` to them (docs/design/assignment.md, "Built-in
// types"). An assignment to one of them is a call of `Op`.

// --- int.carbon

library "[[@TEST_NAME]]";

// The same type selects the `final` impl. A literal, a narrower type and a
// `const` right operand select the impl for a `U` that converts implicitly.
fn F(ref n: i32, m: i32, small: i16, c: const i32) {
  //@dump-sem-ir-begin
  n = m;
  n = 1;
  //@dump-sem-ir-end
  n = small;
  n = c;
}

// --- uint.carbon

library "[[@TEST_NAME]]";

fn F(ref u: u8, v: u8, ref wide: u32, c: const u8) {
  u = v;
  u = 1;
  wide = v;
  u = c;
}

// --- float.carbon

library "[[@TEST_NAME]]";

fn F(ref x: f64, y: f64, single: f32, c: const f64) {
  x = y;
  x = 1.5;
  x = single;
  x = c;
}

// --- bool.carbon

library "[[@TEST_NAME]]";

class Flag {
  var value: bool;
}

impl Flag as Core.ImplicitAs(bool) {
  fn Convert(self) -> bool { return self.value; }
}

// No built-in type converts implicitly to `bool`, so a class with a conversion
// stands in for the narrower type.
fn F(ref b: bool, c: bool, flag: Flag, k: const bool) {
  b = c;
  b = true;
  b = flag;
  b = k;
}

// --- pointer.carbon

library "[[@TEST_NAME]]";

// A pointer type has no literal. `i32*` converts implicitly to `const i32*`.
fn F(ref p: i32*, q: i32*, ref pc: const i32*, k: const (i32*)) {
  p = q;
  pc = q;
  p = k;
}

// --- generic_assign_constraint.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// Each of these types implements `Core.AssignWith(Self)`, so it satisfies
// `Core.Assign`.
fn F(ref n: i32, ref u: u8, ref x: f64, ref b: bool, ref p: i32*,
     m: i32, v: u8, y: f64, c: bool, q: i32*) {
  AssignSame(ref n, m);
  AssignSame(ref u, v);
  AssignSame(ref x, y);
  AssignSame(ref b, c);
  AssignSame(ref p, q);
}

// --- generic_over_builtin_type.carbon

library "[[@TEST_NAME]]";

// The impl for the same type is `final`, so it is selected when the generic is
// checked, for every `N` and `T`.
fn AssignInt[N: Core.IntLiteral](ref a: Core.Int(N), b: Core.Int(N)) {
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

fn AssignUInt[N: Core.IntLiteral](ref a: Core.UInt(N), b: Core.UInt(N)) {
  a = b;
}

fn AssignFloat[N: Core.IntLiteral](ref a: Core.Float(N), b: Core.Float(N)) {
  a = b;
}

fn AssignPointer[T: type](ref a: T*, b: T*) {
  a = b;
}

fn F(ref n: i32, ref u: u8, ref x: f64, ref p: i32*,
     m: i32, v: u8, y: f64, q: i32*) {
  AssignInt(ref n, m);
  AssignUInt(ref u, v);
  AssignFloat(ref x, y);
  AssignPointer(ref p, q);
}

// --- int_literal_constraint.carbon

library "[[@TEST_NAME]]";

fn SetToOne[T: Core.AssignWith(Core.IntLiteral)](ref dst: T) {
  dst = 1;
}

// An integer literal converts implicitly to `i32`, so `i32` implements
// `Core.AssignWith(Core.IntLiteral)`.
fn F(ref n: i32) {
  SetToOne(ref n);
}

// --- generic_implicit_as_operand.carbon

library "[[@TEST_NAME]]";

// The impl for a right operand that converts implicitly, reached from a
// checked generic.
fn AssignFrom[U: Core.ImplicitAs(i32)](ref n: i32, u: U) {
  n = u;
}

fn F(ref n: i32, small: i16) {
  AssignFrom(ref n, small);
}

// --- user_impl_for_other_type.carbon

library "[[@TEST_NAME]]";

class Celsius {
  var degrees: i32;
}

// Only the impl for `i32` itself is `final`: `i32` can be made assignable from
// a type that does not convert to it.
impl i32 as Core.AssignWith(Celsius) {
  fn Op(ref self, other: Celsius) { self = other.degrees; }
}

fn F(ref n: i32, c: Celsius) {
  //@dump-sem-ir-begin
  n = c;
  //@dump-sem-ir-end
}

// --- fail_user_impl_for_pointer.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

// The impl of same-type assignment for pointer types is `final`, so it cannot
// be replaced for a pointer to a class of the user.
impl C* as Core.AssignWith(C*) {
  fn Op(ref self, other: C*) { self->n = other->n; }
}

// --- fail_no_implicit_conversion.carbon

library "[[@TEST_NAME]]";

// `i64` does not convert implicitly to `i32`, so `i32` has no impl for it.
fn Narrowing(ref n: i32, wide: i64) {
  n = wide;
}

// The impl is selected by the type of the literal. Its value does not fit.
fn LiteralTooLarge(ref n: i8) {
  n = 1000;
}

fn IntToBool(ref b: bool) {
  b = 1;
}

// --- pointer_to_base_stays_direct.carbon

library "[[@TEST_NAME]]";

base class Base {}

class Derived {
  extend base: Base;
}

// `Derived*` converts to `Base*` through a conversion that is built into the
// compiler and is not a `Core.ImplicitAs` impl, so `Base*` has no impl for it
// and the assignment is performed directly.
fn F(ref p: Base*, q: Derived*) {
  //@dump-sem-ir-begin
  p = q;
  //@dump-sem-ir-end
}

// --- char_stays_direct.carbon

library "[[@TEST_NAME]]";

// `Core.Char` has no `Core.AssignWith` impl.
fn F(ref c: char, d: char) {
  //@dump-sem-ir-begin
  c = d;
  //@dump-sem-ir-end
  c = 'x';
}
