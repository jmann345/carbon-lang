// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   60
//   15
//   3
//   4
//   3
//
// An impl file can declare interfaces and constraints that no other file can see.
// A function in them that has no body is not a forward declaration: an `impl` or
// a type defines the function.

import Core library "io";
import library "shapes";

fn Run() {
  let square: Square = {.side = 3};
  Core.Print(Perimeter(square));
  Core.Print(DoubledPerimeter(square));
  Core.Print(Scaled(square, 5));
  Core.Print(InClass(square));
  Core.Print(InFunction(square));
  Core.Print(Structural(square));
}
