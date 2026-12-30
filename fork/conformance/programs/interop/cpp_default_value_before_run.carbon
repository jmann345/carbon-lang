// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   1
//   34
//   77
//   6
//
// Global variables of C++ are initialized with calls that leave out an argument,
// before the global variables of Carbon are.

import Core library "io";
import Cpp;

var target: i32 = 77;
class Pair {
  var a: i32;
  var b: bool;
}

fn AddOne(a: i32 = 41) -> i32 { return a + 1; }
fn Not(a: bool = false) -> bool { return not a; }
fn Sum(p: Pair = {.a = 34, .b = true}) -> i32 {
  return if p.b then p.a else 0;
}
fn Pointer(p: i32* = &target) -> i32* { return p; }
fn Constant(a: const i32 = 6) -> i32 { return a; }

inline Cpp '''c++
inline int add_one = Carbon::AddOne();
inline int is_not = Carbon::Not();
inline int sum = Carbon::Sum();
inline int* pointer = Carbon::Pointer();
inline int constant = Carbon::Constant();
inline int Get(int i) {
  int values[] = {add_one, is_not, sum, *pointer, constant};
  return values[i];
}
''';

fn Run() {
  for (i: i32 in Core.Range(5)) {
    Core.Print(Cpp.Get(i));
  }
}
