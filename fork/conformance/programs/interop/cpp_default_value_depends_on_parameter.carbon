// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL C++ gets no default value that depends on a parameter of a generic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// The default value of a method is a constant of the argument for its class.

import Core library "io";
import Cpp;

interface HasValue { let Value: i32; }
class One {}
impl One as HasValue where .Value = 1 {}
class Box(T: HasValue) {
  var n: i32;
  fn Get(self, b: i32 = T.Value) -> i32 { return b; }
}
fn MakeBox() -> Box(One) { return {.n = 0}; }

inline Cpp '''c++
inline int Call() { return Carbon::MakeBox().Get(); }
''';

fn Run() {
  Core.Print(MakeBox().Get());
  Core.Print(Cpp.Call());
}
