// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL the payload of a choice cannot be a class without a `Core.Copy`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   6
//
// A choice can hold any type (docs/design/unions.md, "Relationship to choice
// types"), also a class.

import Core library "io";

class Point {
  var x: i32;
  var y: i32;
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
