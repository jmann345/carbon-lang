// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: interfaces powering language syntax (operators, conversions)
// EXPECT-EXIT: 0
//
// Differential test: the built-in integer, floating-point, `bool` and pointer
// types implement `Core.AssignWith`, so generics constrained on `Core.Assign`
// or `Core.AssignWith(U)` accept them, and the assignments run.

import Core library "io";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

fn SetInt[N: Core.IntLiteral](ref dst: Core.Int(N), src: Core.Int(N)) {
  dst = src;
}

fn SetPtr[T: type](ref dst: T*, src: T*) {
  dst = src;
}

fn NextStep(ref state: i32) -> i32 {
  state = (state * 53 + 29) % 251;
  return state;
}

fn PrintBool(b: bool) {
  if (b) {
    Core.Print(1);
  } else {
    Core.Print(0);
  }
}

fn Run() -> i32 {
  var seed: i32 = 7;

  // Integers: the same type, a wider type, an unsigned type, a symbolic width.
  var a: i32 = 0;
  AssignSame(ref a, NextStep(ref seed));
  Core.Print(a);

  var wide: i64 = 0;
  AssignFrom(ref wide, a);
  Core.Print((wide + 1) as i32);

  var small: u8 = 0;
  AssignSame(ref small, 200 as u8);
  Core.Print((small as i32) + 55);

  SetInt(ref a, NextStep(ref seed));
  Core.Print(a);

  // Floating point.
  var f: f64 = 0.0;
  let half: f64 = 1.5;
  let three: f64 = 3.0;
  AssignSame(ref f, half);
  PrintBool(f + f == three);

  // `bool`.
  var flag: bool = false;
  AssignSame(ref flag, a > 0);
  PrintBool(flag);

  // Pointers.
  var x: i32 = NextStep(ref seed);
  var y: i32 = NextStep(ref seed);
  var p: i32* = &x;
  AssignSame(ref p, &y);
  Core.Print(*p);
  SetPtr(ref p, &x);
  Core.Print(*p);

  // The statement form, outside a generic.
  *p = 5;
  Core.Print(x);
  a = y;
  wide = a;
  Core.Print((wide + 2) as i32);
  f = three;
  PrintBool(f == three);
  flag = not flag;
  PrintBool(flag);
  p = &y;
  Core.Print(*p);
  return 0;
}
