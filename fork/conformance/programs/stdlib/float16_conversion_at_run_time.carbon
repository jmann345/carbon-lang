// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   10
//   6
//   14
//   1
//   10
//   6
//
// Conversions between `f16` and the wider types of values that the compiler
// doesn't know, in Carbon and in C++. On a processor without instructions for
// them, a function of the runtime library converts.

import Core library "io";
import Cpp inline '''c++
inline double Widen(_Float16 x) { return x; }
inline _Float16 Narrow(double x) { return x; }
''';

// Exact for multiples of 1/4.
fn PrintQuarters(x: f64) {
  let four: f64 = 4.0;
  Core.Print((x * four) unsafe as i32);
}

fn ToF64(x: f16) -> f64 { return x; }
fn ToF32(x: f16) -> f32 { return x; }
fn FromF64(x: f64) -> f16 { return x unsafe as f16; }
fn FromF32(x: f32) -> f16 { return x unsafe as f16; }
fn IsLess(x: f16, y: f64) -> bool { return x < y; }

fn Run() -> i32 {
  PrintQuarters(ToF64(2.5));
  PrintQuarters(ToF32(2.5));
  PrintQuarters(ToF64(FromF64(1.5)));
  PrintQuarters(ToF64(FromF32(3.5)));
  if (IsLess(2.5, 3.0)) { Core.Print(1); }
  PrintQuarters(Cpp.Widen(2.5));
  PrintQuarters(Cpp.Widen(Cpp.Narrow(1.5)));
  return 0;
}
