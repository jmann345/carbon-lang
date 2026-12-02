// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// Imported C++ `operator=(int)` routes Carbon simple assignment `c = 42`
// through the C++ assignment operator, mutating `c` in place and printing 42.

import Cpp inline '''c++
struct Cell {
  int value;

  static auto Make(int n) -> Cell { return Cell{n}; }

  auto operator=(int n) -> Cell& {
    value = n;
    return *this;
  }
};
''';

import Core library "io";

fn Run() -> i32 {
  var c: Cpp.Cell = Cpp.Cell.Make(1);
  c = 42;
  Core.Print(c.value);
  return 0;
}
