// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//
// The classes have the same name and another layout. The C++ template takes the
// generic class itself, and has an instance for each.

import Core library "io";
import Cpp inline '''c++
template <template <typename> class Box, typename T>
int First(const Box<T>& box) { return box.first; }
''';

fn A() -> i32 {
  class Pair(T: Core.Copy) {
    var first: T;
    var second: T;
  }
  return Cpp.First({.first = 1, .second = 2} as Pair(i32));
}

fn B() -> i32 {
  class Pair(T: Core.Copy) {
    var second: T;
    var first: T;
  }
  return Cpp.First({.second = 4, .first = 3} as Pair(i32));
}

fn Run() {
  Core.Print(A());
  Core.Print(B());
}
