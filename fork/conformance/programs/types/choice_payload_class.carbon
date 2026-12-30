// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   6
//
// A choice can hold an ordinary class. The literal initializes the
// argument, then At copies the borrowed Point into its payload.

import Core library "io";

class Point {
  var x: i32;
  var y: i32;

  impl as Core.Copy {
    fn Op(self) -> Self { return {.x = self.x, .y = self.y}; }
  }
}

choice Shape { At(p: Point), Nowhere }

fn Print(var shape: Shape) {
  match (shape) {
    case .At(p: Point) => { Core.Print(p.x + p.y); }
    case .Nowhere => { Core.Print(6); }
  }
}

fn Run() {
  Print(Shape.At({.x = 1, .y = 3}));
  Print(Shape.Nowhere);
}
