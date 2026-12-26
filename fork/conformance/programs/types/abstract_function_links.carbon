// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// A program that defines an abstract class with an abstract function links
// and runs, whether or not it makes an object of a derived class
// (docs/design/classes.md, "Abstract classes").

import Core library "io";

abstract class Shape {
  var id: i32;
  abstract fn Area(self) -> i32;
}

fn AreaOf(s: Shape*) -> i32 { return s->Area(); }

fn Run() -> i32 {
  Core.Print(1);
  return 0;
}
