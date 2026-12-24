// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on each call of a method that takes `var self`, here of an interface
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   -3
//   1000
//
// A method that takes `var self` owns the object, also if it belongs to an
// interface (docs/design/values.md: a `var` pattern creates storage). The object
// is destroyed at the end of the statement.

import Core library "io";

interface Eats { fn Eat(var self) -> i32; }

class Object {
  var id: i32;
  impl as Eats { fn Eat(var self) -> i32 { return self.id; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }

fn Run() -> i32 {
  Core.Print(Make(3).(Eats.Eat)());
  Core.Print(1000);
  return 0;
}
