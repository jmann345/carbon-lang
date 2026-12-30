// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   2
//   101
//   1
//   103
//   3
//   -103
//   -101
//   -102
//   -9
//   123
//   -903
//   -2
//   -1
//   -3
//   102
//   2
//   101
//   1
//   103
//   3
//   -103
//   -101
//   -102
//   -9
//   123
//   -903
//   -2
//   -1
//   -3
//
// Both the pending return and the returned variable finish the fields
// in written order. The sources die before the local guard. After Show
// the caller destroys the envelope and then its fields in reverse
// declaration order, including both fields of the nested struct.

import Core library "io";

class Source {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(100 + self.id)); }
  }
}

class Cell {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Start(id: i32) -> Source {
  Core.Print(100 + id);
  return {.id = id};
}

impl Source as Core.ImplicitAs(Cell) {
  fn Convert(self) -> Cell {
    Core.Print(self.id);
    return {.id = self.id};
  }
}

class Envelope {
  var tail: Cell;
  var pair: {.a: Cell, .b: Cell};
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(900 + self.tail.id)); }
  }
}

fn Build(early: bool) -> auto {
  var unused guard: Cell = {.id = 9};
  if (early) {
    return {.pair = {.b = Start(2), .a = Start(1)}, .tail = Start(3)};
  }
  returned var e: Envelope =
      {.pair = {.b = Start(2), .a = Start(1)}, .tail = Start(3)};
  return var;
}

fn Show(e: Envelope) {
  Core.Print(100 * e.pair.a.id + 10 * e.pair.b.id + e.tail.id);
}

fn Run() {
  Show(Build(true));
  Show(Build(false));
}
