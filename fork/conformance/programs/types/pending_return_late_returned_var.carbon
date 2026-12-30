// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   208
//   38
//   103
//   208
//   38
//
// The later returned variable supplies the destination type of the
// earlier literal. In both paths the Reader conversion observes 3 before
// Step changes the cell, even though the fields are declared in reverse.

import Core library "io";

class Cell { var n: i32; }
class Reader { var c: Cell*; }
class Pair { var after: i32; var before: i32; }

impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(100 + self.c->n);
    return self.c->n;
  }
}

fn Step(ref c: Cell) -> i32 {
  c.n += 5;
  Core.Print(200 + c.n);
  return c.n;
}

fn Make(early: bool) -> auto {
  var c: Cell = {.n = 3};
  let reader: Reader = {.c = &c};
  if (early) {
    return {.before = reader, .after = Step(ref c)};
  }
  returned var p: Pair = {.before = reader, .after = Step(ref c)};
  return var;
}

fn Show(p: Pair) { Core.Print(10 * p.before + p.after); }

fn Run() -> i32 {
  Show(Make(true));
  Show(Make(false));
  return 0;
}
