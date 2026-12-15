// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// DESIGN-DOCS-SAMPLE: docs/design/interoperability/README.md, "The operator interoperability model", block
// EXPECT-STDOUT:
//   42
// QUOTE: calls the `operator=` that C++ overload resolution selects for the operands

import Core library "io";

import Cpp inline '''c++
struct Cell {
  int value;
  static Cell Make(int n) { return Cell{n}; }
  Cell& operator=(int n) {
    value = n;
    return *this;
  }
};
''';

fn Run() -> i32 {
  var c: Cpp.Cell = Cpp.Cell.Make(1);
  // Calls `Cell::operator=(int)`.
  c = 42;
  Core.Print(c.value);
  return 0;
}
