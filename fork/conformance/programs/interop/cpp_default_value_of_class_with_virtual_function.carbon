// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL C++ copies a class with a virtual function with the vtable that Clang makes for it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//
// The virtual function is called on a default value, once from Carbon and once
// from C++.

import Core library "io";
import Cpp;

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}
fn Take(shape: Shape = {.n = 4}) -> i32 { return shape.Get(); }

inline Cpp '''c++
inline int Call() { return Carbon::Take(); }
''';

fn Run() {
  Core.Print(Take());
  Core.Print(Cpp.Call());
}
