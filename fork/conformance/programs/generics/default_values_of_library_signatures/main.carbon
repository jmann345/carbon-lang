// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   40
//   40
//   30
//   426
//   426
//   136
//   18
//   1062
//   462
//
// A call can leave out an argument for which the interface or the base class
// has a default value, also if the function of the impl or the override has
// none, or has a parameter of another type.

import Core library "io";
import library "shapes";

class Tens {
  var n: i32;
  impl as Scaled(4) {
    fn Scale(self, by: i32) -> i32 { return self.n * by; }
    fn Area(unused self, (a: i32, b: i32), c: i64) -> i32 {
      return a * 100 + b * 10 + (if c == 4 then 6 else 0);
    }
  }
}

class Square {
  extend base: Grid(6);
  override fn Cell(unused self, (x: i32, y: i32), step: i64, var count: i32)
      -> i32 {
    count += 1;
    return count * 100 + (if step == 6 then 60 else 0) + x * y;
  }
}

fn Scale[T: Scaled(4)](x: T) -> i32 { return x.Scale(); }
fn Area[T: Scaled(4)](x: T) -> i32 { return x.Area(); }

fn Cell(grid: Grid(6)*) -> i32 { return grid->Cell((1, 2)); }

fn Run() {
  let tens: Tens = {.n = 10};
  Core.Print(tens.(Scaled(4).Scale)());
  Core.Print(Scale(tens));
  Core.Print(tens.(Scaled(4).Scale)(3));
  Core.Print(tens.(Scaled(4).Area)());
  Core.Print(Area(tens));
  Core.Print(tens.(Scaled(4).Area)((1, 3)));

  var grid: Grid(6) = {};
  Core.Print(Cell(&grid));
  var square: Square = {.base = {}};
  Core.Print(Cell(&square.base));
  let as_grid: Grid(6)* = &square.base;
  Core.Print(as_grid->Cell((1, 2), 6, 3));
}
