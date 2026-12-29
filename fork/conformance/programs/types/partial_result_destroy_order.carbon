// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   12
//   -2
//   -1
//   3
//   4
//   34
//   -4
//   -3
//   5
//   6
//   56
//   -6
//   -5
//
// Make prints each ID, and destruction prints its negative. The objects that
// one statement makes are destroyed in reverse order of the calls that made
// them, as in types/class_nested_call_cleanup. It is the same if these calls
// return a `partial` class, whose objects get their vtable pointer after the
// call, when the argument is converted.

import Core library "io";

base class Shape {
  var id: i32;
  fn Make(id: i32) -> partial Self {
    Core.Print(id);
    return {.id = id};
  }
  virtual fn Get(self) -> i32 { return self.id; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.Get()); } }
}

fn Read(x: Shape) -> i32 { return x.Get(); }
fn Use(x: Shape, k: i32) -> i32 { return x.Get() * 10 + k; }
fn UseVar(var x: Shape, k: i32) -> i32 { return x.Get() * 10 + k; }
fn UseTuple(x: (Shape, i32)) -> i32 { return x.0.Get() * 10 + x.1; }

fn Run() -> i32 {
  Core.Print(Use(Shape.Make(1), Read(Shape.Make(2))));
  Core.Print(UseVar(Shape.Make(3), Read(Shape.Make(4))));
  Core.Print(UseTuple((Shape.Make(5), Read(Shape.Make(6)))));
  return 0;
}
