// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   130
//   130
//   130
//   130
//   13
//   13
//
// C++ code names a view of a variable for the first time in the middle of an
// expression. That doesn't change the expression: C++ still destroys the temporary
// at the end of it, so `alive` is 0 then, and the lambda still uses `ten` only for
// its value, so it doesn't have to capture it.

import Core library "io";
import Cpp;

class Length {
  var meters: i32;
}

class Printable {
  adapt Length;
  fn Get(self) -> i32 { return (self as Length).meters; }
}

var num: i32 = 3;
let ref view: const i32 = num;

var length: Length = {.meters = 3};
let ref printable: Printable = length as Printable;

var other: i32 = 3;
let ref other_view: const i32 = other;

inline Cpp '''c++
int first_num = Carbon::num;
int first_length = Carbon::length.meters;
int first_other = Carbon::other;

int alive = 0;
struct Temporary {
  Temporary() { ++alive; }
  ~Temporary() { --alive; }
  int Get() const { return alive; }
};
int ReadConstView() {
  int sum = Temporary().Get() * 10 + Carbon::view;
  return sum * 10 + alive;
}
int ReadAdapter() {
  int sum = Temporary().Get() * 10 + Carbon::printable.Get();
  return sum * 10 + alive;
}
int ReadInLambda() {
  const int ten = 10;
  auto add = [] { return ten + Carbon::other_view; };
  return add();
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.ReadConstView());
  Core.Print(Cpp.ReadConstView());
  Core.Print(Cpp.ReadAdapter());
  Core.Print(Cpp.ReadAdapter());
  Core.Print(Cpp.ReadInLambda());
  Core.Print(Cpp.ReadInLambda());
  return 0;
}
