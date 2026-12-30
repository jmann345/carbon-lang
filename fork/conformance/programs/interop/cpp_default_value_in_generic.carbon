// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   3
//   5
//   203
//
// C++ names a function with a default value first in a `decltype`, and calls
// functions whose default value depends on a compile-time parameter with each
// argument.

import Core library "io";
import Cpp;

fn Take[T: type](unused x: T, b: i32 = 7) -> i32 { return b; }

interface HasValue { let Value: i32; }
class One {}
impl One as HasValue where .Value = 1 {}
class Box(T: HasValue) {
  var n: i32;
  fn Get(self, b: i32 = T.Value) -> i32 { return b; }
}
fn MakeBox() -> Box(One) { return {.n = 0}; }

fn Last(b: i32, generic N: i32, c: i32 = N) -> i32 {
  return N * 100 + b * 0 + c;
}

inline Cpp '''c++
using Result = decltype(Carbon::Take(1));
inline Result Decltype() { return Carbon::Take(1); }
inline Result AllArguments() { return Carbon::Take(1, 3); }
inline int Method() { return Carbon::MakeBox().Get(5); }
''';

fn Run() {
  Core.Print(Cpp.Decltype());
  Core.Print(Cpp.AllArguments());
  Core.Print(Cpp.Method());
  Core.Print(Last(1, 2, 3));
}
