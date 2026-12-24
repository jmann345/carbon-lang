// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH a call of a method that takes `var self` by its simple name, as in `Make(3).Get()`, copies a temporary object instead of using it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   -3
//   1000
//   4
//   -4
//   1001
//   -4
//
// A method that takes `var self` has an object of its own: the temporary that
// it is called on, or a copy of a variable (docs/design/values.md: a `var`
// pattern creates storage). It is destroyed at the end of the statement. `self`
// is "initialized by `x`" in `x.Get()` (docs/design/expressions/member_access.md),
// and an initializing expression initializes an object without a copy.

import Core library "io";

class Items { var count: i32; }

class Object {
  var id: i32;
  fn Get(var self) -> Items { return {.count = self.id}; }
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }

fn Run() -> i32 {
  Core.Print(Make(3).Get().count);
  Core.Print(1000);
  var object: Object = Make(4);
  Core.Print(object.Get().count);
  Core.Print(1001);
  return 0;
}
