// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL no object can be made of a class that extends an abstract class
// EXPECT-EXIT: 42
//
// A final class that extends an abstract class and defines its abstract method
// can be the type of a local variable: only the abstract class itself cannot be
// instantiated (docs/design/README.md, "Inheritance").

abstract class Shape { abstract fn Area(self) -> i32; }

class Rectangle {
  extend base: Shape;
  var width: i32;
  var height: i32;
  override fn Area(self) -> i32 { return self.width * self.height; }
}

fn AreaOf(shape: Shape*) -> i32 { return shape->Area(); }

fn Run() -> i32 {
  var r: Rectangle = {.base = {}, .width = 6, .height = 7};
  return AreaOf(&r);
}
