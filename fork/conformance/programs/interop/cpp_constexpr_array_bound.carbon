// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 42
//
// A C++ constant used as an array bound has to supply its integer value at
// compile time. The array types agree with those formed from the literals.

import Cpp inline '''c++
inline constexpr int rows = 2;
struct Matrix {
  static constexpr unsigned columns = 3;
};
''';

alias Columns = Cpp.Matrix.columns;

fn Sum(a: array(i32, 2), b: array(i32, 3)) -> i32 {
  return a[1] + b[2];
}

fn Run() -> i32 {
  var a: array(i32, Cpp.rows) = (1, 17);
  var b: array(i32, Columns) = (2, 3, 25);
  return Sum(a, b);
}
