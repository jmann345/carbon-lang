// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   43
//
// Both tuples can move by copying their bytes. There are no elements
// in zero rows of one element or in one row of zero elements.

import Core library "io";
import Cpp inline '''c++
struct Element {
  int n;
  ~Element() {}
};
''';

fn Run() -> i32 {
  var a: (i32, array(array(Cpp.Element, 1), 0), i32) = (1, (), 2);
  a = (a.2, (), a.0);
  Core.Print(10 * a.0 + a.2);

  var b: (i32, array(array(Cpp.Element, 0), 1), i32) = (3, ((),), 4);
  b = (b.2, ((),), b.0);
  Core.Print(10 * b.0 + b.2);
  return 0;
}
