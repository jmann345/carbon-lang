// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   36
//   28
//   128
//   128
//   2
//   -28
//   8
//   24
//   36
//   14
//   41
//   50
//   14
//   41
//   50
//   50
//   14
//   50
//   14
//   41
//   41
//   14
//   50
//   14
//   50
//   18
//   72
//   36
//   34
//   30
//   -2
//   100
//   4
//   62
//   62
//   50
//   -38
//
// The operators for which one operand converts to the floating-point type of
// the other one, with that operand on each side. The order of the operands
// decides each result, so an operator that calls another operator's builtin or
// swaps its operands prints something else. The checked generics convert an
// operand of a symbolic type to a floating-point type of symbolic width.

import Core library "io";

// Exact for multiples of 1/4.
fn PrintQuarters(x: f64) {
  let four: f64 = 4.0;
  Core.Print((x * four) unsafe as i32);
}

fn Bit(b: bool, value: i32) -> i32 {
  if (b) { return value; }
  return 0;
}

// The sum of 1 for `==`, 2 for `!=`, 4 for `<`, 8 for `<=`, 16 for `>` and 32
// for `>=`: 14 for less, 41 for equal, 50 for greater.
fn FloatLeft(x: f64, n: i32) -> i32 {
  return Bit(x == n, 1) + Bit(x != n, 2) + Bit(x < n, 4) + Bit(x <= n, 8) +
         Bit(x > n, 16) + Bit(x >= n, 32);
}

fn FloatRight(n: i32, x: f64) -> i32 {
  return Bit(n == x, 1) + Bit(n != x, 2) + Bit(n < x, 4) + Bit(n <= x, 8) +
         Bit(n > x, 16) + Bit(n >= x, 32);
}

fn GenericLeft[N: Core.IntLiteral, T: Core.ImplicitAs(Core.Float(N))]
    (x: Core.Float(N), t: T) -> i32 {
  return Bit(x == t, 1) + Bit(x != t, 2) + Bit(x < t, 4) + Bit(x <= t, 8) +
         Bit(x > t, 16) + Bit(x >= t, 32);
}

fn GenericRight[N: Core.IntLiteral, T: Core.ImplicitAs(Core.Float(N))]
    (t: T, x: Core.Float(N)) -> i32 {
  return Bit(t == x, 1) + Bit(t != x, 2) + Bit(t < x, 4) + Bit(t <= x, 8) +
         Bit(t > x, 16) + Bit(t >= x, 32);
}

class Box(T: type) {
  var value: T;
}

// Calls the two generics above from a third one.
fn BoxBoth[N: Core.IntLiteral, T: Core.Copy & Core.ImplicitAs(Core.Float(N))]
    (x: Core.Float(N), box: Box(T)) {
  Core.Print(GenericLeft(x, box.value));
  Core.Print(GenericRight(box.value, x));
}

fn GenericSubAssign[N: Core.IntLiteral, T: Core.ImplicitAs(Core.Float(N))]
    (ref x: Core.Float(N), t: T) {
  x -= t;
}

// Converts to `f64`. The library has its own `-` and its own ordering for a
// `f64` on the left of a `Meters`; the ordering is true for every operator.
class Meters {
  var value: f64;
}

impl Meters as Core.ImplicitAs(f64) {
  fn Convert(self) -> f64 { return self.value; }
}

impl f64 as Core.SubWith(Meters) where .Result = f64 {
  fn Op(unused self, unused other: Meters) -> f64 { return 25.0; }
}

impl f64 as Core.OrderedWith(Meters) {
  fn Less(unused self, unused other: Meters) -> bool { return true; }
  fn LessOrEquivalent(unused self, unused other: Meters) -> bool { return true; }
  fn Greater(unused self, unused other: Meters) -> bool { return true; }
  fn GreaterOrEquivalent(unused self, unused other: Meters) -> bool { return true; }
}

fn FloatMeters(x: f64, m: Meters) -> i32 {
  return Bit(x == m, 1) + Bit(x != m, 2) + Bit(x < m, 4) + Bit(x <= m, 8) +
         Bit(x > m, 16) + Bit(x >= m, 32);
}

fn Run() -> i32 {
  let x: f64 = 8.0;
  let single: f32 = 0.5;
  let n: i32 = 1;

  PrintQuarters(n + x);
  PrintQuarters(x - n);
  PrintQuarters(4 * x);
  PrintQuarters(x * 4);
  PrintQuarters(4 / x);
  PrintQuarters(n - x);
  PrintQuarters(x / 4);
  PrintQuarters((x - 5) / single);
  PrintQuarters(x + n);

  Core.Print(FloatLeft(1.0, 2));
  Core.Print(FloatLeft(2.0, 2));
  Core.Print(FloatLeft(3.0, 2));
  Core.Print(FloatRight(1, 2.0));
  Core.Print(FloatRight(2, 2.0));
  Core.Print(FloatRight(3, 2.0));

  // Less, equal and greater, for `f64` with `f32`, `i32`, `f16` and `f64`, and
  // for `f32` with `i16`.
  BoxBoth(x, {.value = single} as Box(f32));
  BoxBoth(x, {.value = n} as Box(i32));
  BoxBoth(x, {.value = 8.0} as Box(f16));
  BoxBoth(x, {.value = 9.0} as Box(f64));
  BoxBoth(single, {.value = 1} as Box(i16));

  var y: f64 = 4.0;
  y += single;
  PrintQuarters(y);
  y *= 4;
  PrintQuarters(y);
  y /= 2.0;
  PrintQuarters(y);
  GenericSubAssign(ref y, single);
  PrintQuarters(y);
  GenericSubAssign(ref y, n);
  PrintQuarters(y);
  GenericSubAssign(ref y, x);
  PrintQuarters(y);

  // The operators of the library for `f64` and `Meters` are selected, in a
  // checked generic too. Every other operator converts `m` to 9.0.
  let m: Meters = {.value = 9.0};
  PrintQuarters(x - m);
  PrintQuarters(m - x);
  Core.Print(FloatMeters(x, m));
  Core.Print(GenericLeft(x, m));
  Core.Print(GenericRight(m, x));
  GenericSubAssign(ref y, m);
  PrintQuarters(y);
  return 0;
}
