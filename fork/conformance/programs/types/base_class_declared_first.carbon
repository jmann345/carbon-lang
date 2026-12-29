// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// KNOWN-FAIL: COMPILE-FAIL a class that is declared before its definition is final, whatever modifier the definition has
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// `base` and `abstract` are only on the definition of a class
// (docs/design/declaring_entities.md, "Modifier keywords").

import Core library "io";

class Shape;
base class Shape { var sides: i32; }

class Triangle { extend base: Shape; }

fn Run() {
  let triangle: Triangle = {.base = {.sides = 3}};
  Core.Print(triangle.base.sides);
}
