// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL overriding a function that takes `var self` is not supported yet, because only the override could copy the whole object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   400
//   400
//
// A call of a `virtual` method runs the implementation of the class of the
// object that it is called on, also if the method gets a copy of that object.
// `override_takes_var_self` has the form that works: `self` in the base class.

import Core library "io";

base class Shape {
  var sides: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.sides = self.sides}; } }
  virtual fn Area(var self) -> i32 { return self.sides; }
}

class Square {
  extend base: Shape;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.base = {.sides = self.sides}}; }
  }
  override fn Area(var self) -> i32 { return self.sides * 100; }
}

fn AreaOfBase(p: Shape*) -> i32 { return p->Area(); }

fn Run() -> i32 {
  var square: Square = {.base = {.sides = 4}};
  Core.Print(square.Area());
  Core.Print(AreaOfBase(&square as Shape*));
  return 0;
}
