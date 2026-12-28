// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   12
//
// Only one specific of Owner needs an array destructor. The other must
// retain its trivial destructor even in the same file.

import Core library "io";
import Cpp;

class Item { var n: i32; }
class Plain { var n: i32; }
impl array(Item, 2) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(10 * self[0].n + self[1].n); }
}
class Owner(T: type) { var a: array(T, 2); }
fn First() -> Owner(Plain) { return {.a = ({.n = 7}, {.n = 8})}; }
fn Second() -> Owner(Item) { return {.a = ({.n = 1}, {.n = 2})}; }

inline Cpp '''c++
inline int PlainTrait() {
  return __is_trivially_destructible(decltype(Carbon::First()));
}
inline int ItemTrait() {
  return __is_trivially_destructible(decltype(Carbon::Second()));
}
inline void InCpp() {
  auto plain = Carbon::First();
  auto item = Carbon::Second();
}
''';

fn Run() {
  Core.Print(Cpp.PlainTrait());
  Core.Print(Cpp.ItemTrait());
  Cpp.InCpp();
}
