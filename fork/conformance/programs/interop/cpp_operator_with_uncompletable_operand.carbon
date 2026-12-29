// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL C++ completes the class Pair to look for a conversion, and it has a field with no C++ type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//
// C++ can't have an object of Pair, but it can still add an int.

import Core library "io";
import Cpp;

class X { var v: i32; }
class Pair { var both: (i32, i32); }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other; }
}
impl X as Core.AddWith(Pair) where .Result = i32 {
  fn Op(self, other: Pair) -> i32 { return self.v + other.both.0; }
}

inline Cpp '''c++
struct ToInt { operator int() const { return 1; } };
inline int Add(const Carbon::X& x) { return x + ToInt(); }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.Add(x));
  return 0;
}
