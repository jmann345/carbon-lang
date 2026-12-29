// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   37
//   5

import Core library "io";
import Cpp inline '''c++
struct Point { int n; };
inline Point MakePoint() { return {37}; }
''';

class Box(T: Core.Copy) { var value: T; }

class Outer {
  var first: i32;
  var item: Box(Cpp.Point);
  var last: i32;
}

fn Run() {
  var outer: Outer = {.first = 2, .item = {.value = Cpp.MakePoint()}, .last = 5};
  Core.Print(outer.first);
  Core.Print(outer.item.value.n);
  Core.Print(outer.last);
}
