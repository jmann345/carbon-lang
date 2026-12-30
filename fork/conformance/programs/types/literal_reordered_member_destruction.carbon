// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   202
//   103
//   203
//   101
//   201
//   123
//   -101
//   -103
//   -102
//   -203
//   -202
//   -201
//
// The fields are written b, c, a. Each source (100) converts to its cell
// (200) before the next source starts. At scope exit the independent
// sources die a, c, b, then the row's members die c, b, a.

import Core library "io";

class Source {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(100 + self.id)); }
  }
}

class Cell {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(200 + self.id)); }
  }
}

fn Start(id: i32) -> Source {
  Core.Print(100 + id);
  return {.id = id};
}

impl Source as Core.ImplicitAs(Cell) {
  fn Convert(self) -> Cell {
    Core.Print(200 + self.id);
    return {.id = self.id};
  }
}

fn Run() -> i32 {
  var row: {.a: Cell, .b: Cell, .c: Cell} =
      {.b = Start(2), .c = Start(3), .a = Start(1)};
  Core.Print(100 * row.a.id + 10 * row.b.id + row.c.id);
  return 0;
}
