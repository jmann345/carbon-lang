// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// Differential pair: cpp_constexpr_result_diff.diff.cpp does the same in C++.
// The result of a `constexpr` C++ function initializes a variable, is assigned,
// is a field of an object and is returned, both for constant arguments and for
// arguments that are known only at run time.

import Core library "io";

import Cpp inline '''c++
enum class Level : short { Low = 3, High = 4 };
inline short shared = 70;

constexpr short Half(short x) { return x / 2; }
constexpr bool IsLarge(int x) { return x > 5; }
constexpr float HalfOf(float x) { return x / 2; }
constexpr unsigned char Low(int x) { return x % 256; }
constexpr Level LevelOf(int x) { return x > 5 ? Level::High : Level::Low; }
constexpr short* _Nonnull Shared() { return &shared; }

inline int Number(Level level) { return static_cast<int>(level); }
''';

class Pair {
  var a: i16;
  var b: i16;
}

fn Opaque(n: i32) -> i32 { return n; }

// Leaves values on the stack, which a variable without a value would show.
fn FillStack() -> i32 {
  var fill: array(i32, 8) = (-1, -1, -1, -1, -1, -1, -1, -1);
  return fill[Opaque(3)];
}

fn Variables() {
  var half: i16 = Cpp.Half(10);
  var large: bool = Cpp.IsLarge(10);
  var half_of: f32 = Cpp.HalfOf(9.0);
  var low: u8 = Cpp.Low(260);
  var level: Cpp.Level = Cpp.LevelOf(10);
  var pointer: i16* = Cpp.Shared();
  Core.Print(half as i32);
  Core.Print(if large then 1 else 0);
  Core.Print(if half_of == 4.5 then 1 else 0);
  Core.Print(low as i32);
  Core.Print(Cpp.Number(level));
  Core.Print(*pointer as i32);

  half = Cpp.Half(12);
  large = Cpp.IsLarge(1);
  level = Cpp.LevelOf(1);
  Core.Print(half as i32);
  Core.Print(if large then 1 else 0);
  Core.Print(Cpp.Number(level));
}

fn Fields(n: i16) {
  var constant: Pair = {.a = Cpp.Half(20), .b = Cpp.Half(22)};
  Core.Print(constant.a as i32);
  Core.Print(constant.b as i32);
  var mixed: Pair = {.a = Cpp.Half(n), .b = Cpp.Half(24)};
  Core.Print(mixed.a as i32);
  Core.Print(mixed.b as i32);
}

fn ReturnHalf() -> i16 { return Cpp.Half(30); }
fn ReturnLarge() -> bool { return Cpp.IsLarge(30); }
fn ReturnLevel() -> Cpp.Level { return Cpp.LevelOf(30); }
fn ReturnRuntime(n: i16) -> i16 { return Cpp.Half(n); }

fn InTemplate(template N: i16) -> i16 {
  var half: i16 = Cpp.Half(N);
  Core.Print(half as i32);
  return Cpp.Half(N);
}

fn Run() {
  Core.Print(FillStack());
  Variables();
  Core.Print(FillStack());
  Fields(Opaque(18) as i16);
  Core.Print(ReturnHalf() as i32);
  Core.Print(if ReturnLarge() then 1 else 0);
  Core.Print(Cpp.Number(ReturnLevel()));
  Core.Print(ReturnRuntime(Opaque(32) as i16) as i32);
  Core.Print(InTemplate(40) as i32);
  Core.Print(InTemplate(42) as i32);
}
