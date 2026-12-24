// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ reads the field of the base class where the derived class has an alias of another field under its name
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// In `Derived`, `x` is another name for the field `y`, in Carbon and in C++.

import Core library "io";
import Cpp;
import library "classes";

inline Cpp '''c++
int ReadX(const Carbon::Derived& d) { return d.x; }
''';

fn Run() -> i32 {
  var derived: Derived = {.base = {.x = 1, .y = 2}};
  Core.Print(derived.x);
  Core.Print(Cpp.ReadX(derived));
  return 0;
}
