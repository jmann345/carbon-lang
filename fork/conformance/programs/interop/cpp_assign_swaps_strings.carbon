// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH an assignment from a literal that reads the variable reads a new value if an element is a C++ object that copying its bytes doesn't move
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//
// The right-hand side reads the old value of the variable
// (docs/design/assignment.md, "Tuples, structs, choice types, and data
// classes"), also if the elements are C++ objects such as strings.

import Core library "io";
import Cpp inline '''c++
#include <string>
inline std::string Repeat(int n) { return std::string(n, 'x'); }
inline int Length(const std::string& s) { return static_cast<int>(s.size()); }
''';

fn Run() -> i32 {
  var pair: (Cpp.std.string, Cpp.std.string) = (Cpp.Repeat(1), Cpp.Repeat(2));
  pair = (pair.1, pair.0);
  Core.Print(Cpp.Length(pair.0));
  Core.Print(Cpp.Length(pair.1));
  return 0;
}
