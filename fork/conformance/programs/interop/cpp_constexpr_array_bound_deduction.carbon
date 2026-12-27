// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 42
//
// The field has the same type as an array with literal bound 3. Second
// deduces that bound from the field and bound 2 from the local array.

import Cpp inline '''c++
inline constexpr int cols = 3;
struct Shape { static constexpr unsigned rows = 2; };
''';

class Row { var cells: array(i32, Cpp.cols); }

fn Second[N: Core.IntLiteral](values: array(i32, N)) -> i32 {
  return values[1];
}

fn Run() -> i32 {
  var r: Row = {.cells = (1, 20, 3)};
  let p: array(i32, 3)* = &r.cells;
  var s: array(i32, Cpp.Shape.rows) = (4, 22);
  return Second(*p) + Second(s);
}
