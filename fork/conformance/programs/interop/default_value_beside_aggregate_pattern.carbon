// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   47
//   47
//   45
//   2
//   30
//   7
//
// C++ leaves out arguments of Carbon functions that have a tuple or struct
// pattern without elements, or with one, beside a parameter with a default value
// (docs/design/functions_overloading.md, D-OV-4).

import Core library "io";
import Cpp;

fn AfterOne(a: i32, b: i32 = 7, () = ()) -> i32 { return a * 10 + b; }
fn EmptyStruct(a: i32 = 2, {} = {}) -> i32 { return a; }

class Length {
  var n: i32;
  fn Scale(self, factor: i32 = 10, () = ()) -> i32 { return self.n * factor; }
}
impl Length as Core.ImplicitAs((Length,)) {
  fn Convert(self) -> (Length,) { return ({.n = self.n},); }
}
fn OneElement((a: Length,), b: i32 = 4) -> i32 { return a.n + b; }

inline Cpp '''c++
inline int LeaveOut() { return Carbon::AfterOne(4); }
inline int PassAll() { return Carbon::AfterOne(4, 5); }
inline int CallEmptyStruct() { return Carbon::EmptyStruct(); }
inline int CallScale(const Carbon::Length& a) { return a.Scale(); }
inline int CallOneElement(const Carbon::Length& a) {
  return Carbon::OneElement(a);
}
''';

fn Run() {
  Core.Print(AfterOne(4));
  Core.Print(Cpp.LeaveOut());
  Core.Print(Cpp.PassAll());
  Core.Print(Cpp.CallEmptyStruct());
  let length: Length = {.n = 3};
  Core.Print(Cpp.CallScale(length));
  Core.Print(Cpp.CallOneElement(length));
}
