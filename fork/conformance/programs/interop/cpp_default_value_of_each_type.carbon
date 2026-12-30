// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//   341
//   1
//   34
//   9
//   123
//   6
//   2
//
// C++ leaves out arguments of class types that can't be copied, of an empty class,
// an array, a `const` type and a choice.

import Core library "io";
import Cpp;

class Pair {
  var a: i32;
  var b: i64;
}
class Outer {
  var pair: Pair;
  var c: bool;
}
class Empty {}
base class Base { var a: i32; }
class Derived {
  extend base: Base;
  var d: i32;
}
class Generic(T: type) { var t: T; }
choice Answer { No, Yes }

fn TakePair(p: Pair = {.a = 3, .b = 4}) -> i32 {
  return p.a * 10 + (p.b as i32);
}
fn TakeOuter(o: Outer = {.pair = {.a = 3, .b = 4}, .c = true}) -> i32 {
  return TakePair(o.pair) * 10 + (if o.c then 1 else 0);
}
fn TakeEmpty(unused e: Empty = {}) -> i32 { return 1; }
fn TakeDerived(d: Derived = {.base = {.a = 3}, .d = 4}) -> i32 {
  return d.base.a * 10 + d.d;
}
fn TakeGeneric(g: Generic(i32) = {.t = 9}) -> i32 { return g.t; }
fn TakeArray(a: array(i32, 3) = (1, 2, 3)) -> i32 {
  return a[0] * 100 + a[1] * 10 + a[2];
}
fn TakeConst(c: const i32 = 6) -> i32 { return c; }
fn TakeChoice(a: Answer = Answer.Yes) -> i32 {
  match (a) {
    case .No => { return 1; }
    case .Yes => { return 2; }
  }
}

inline Cpp '''c++
inline int Get(int i) {
  int values[] = {Carbon::TakePair(),    Carbon::TakeOuter(),
                  Carbon::TakeEmpty(),   Carbon::TakeDerived(),
                  Carbon::TakeGeneric(), Carbon::TakeArray(),
                  Carbon::TakeConst(),   Carbon::TakeChoice()};
  return values[i];
}
''';

fn Run() {
  for (i: i32 in Core.Range(8)) {
    Core.Print(Cpp.Get(i));
  }
}
