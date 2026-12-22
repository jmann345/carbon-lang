// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   5
//   123
//   123
//   127
//
// `match` on a `choice` that is a file-scope variable, not a copy of it in a
// local variable or a parameter. The payloads of the alternatives overlap
// (docs/design/README.md, "Unions": choice types lower onto the layout of a
// union, whose fields are all at offset zero), so the bindings of the second
// and the third alternative with a payload must read the values that the
// variable was given: 3 * 4, then 5, then 1, 2 and 3. `TotalOf` matches the
// same value through a parameter and must agree, also after a write through a
// `ref` binding adds 4 to the last field.

import Core library "io";

choice Shape {
  Dot,
  Circle(radius: i32),
  Box(width: i32, height: i32),
  Triangle(a: i32, b: i32, c: i32)
}

fn RuntimeSeed(x: i32) -> i32 { return x + 20; }

var shape: Shape = Shape.Box(RuntimeSeed(-17), RuntimeSeed(-16));

// Matches the variable itself.
fn Total() -> i32 {
  match (shape) {
    case .Dot => { return 0; }
    case .Circle(radius: i32) => { return radius; }
    case .Box(width: i32, height: i32) => { return width * height; }
    case .Triangle(a: i32, b: i32, c: i32) => { return a * 100 + b * 10 + c; }
  }
  return -1;
}

// Matches a value parameter.
fn TotalOf(s: Shape) -> i32 {
  match (s) {
    case .Dot => { return 0; }
    case .Circle(radius: i32) => { return radius; }
    case .Box(width: i32, height: i32) => { return width * height; }
    case .Triangle(a: i32, b: i32, c: i32) => { return a * 100 + b * 10 + c; }
  }
  return -1;
}

fn Run() -> i32 {
  Core.Print(Total());
  shape = Shape.Circle(RuntimeSeed(-15));
  Core.Print(Total());
  shape = Shape.Triangle(RuntimeSeed(-19), 2, RuntimeSeed(-17));
  Core.Print(Total());
  Core.Print(TotalOf(shape));
  // A `ref` binding is a reference to the payload in the variable.
  match (shape) {
    case .Triangle(unused a: i32, unused b: i32, ref c: i32) => { c += 4; }
    default => { return 1; }
  }
  Core.Print(TotalOf(shape));
  return 0;
}
