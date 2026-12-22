// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on an override of a C++ virtual method that returns a reference
// EXPECT-EXIT: 42
//
// C++ writes to a field of a Carbon class through the `int&` that the class's
// override of a C++ virtual function returns. A Carbon class can override its
// C++ base's virtual functions (docs/design/interoperability/README.md,
// "Accessing C++ classes, structs, and members").

import Cpp inline '''c++
struct Table { int slot = 0; virtual int& Slot() { return slot; } };
inline void Fill(Table& table) { table.Slot() = 42; }
''';

class Cell {
  extend base: Cpp.Table;
  var n: i32;
  override fn Slot(ref self) -> ref i32 { return self.n; }
}

fn Run() -> i32 {
  var cell: Cell = {.base = Cpp.Table.Table(), .n = 0};
  Cpp.Fill(ref cell);
  return cell.n;
}
