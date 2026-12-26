// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   1000
//   2
//   2
//   -2
//   1001
//
// A temporary object is destroyed once at the end of its statement
// (docs/design/values.md), also when a method that takes `var self` is named
// on it and not called. When the method is called, the temporary is its
// `self` (docs/design/expressions/member_access.md) and is not copied.

import Core library "io";

class Object {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
  impl as Core.Copy { fn Op(self) -> Self { Core.Print(100 + self.id); return {.id = self.id}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }

fn Run() -> i32 {
  Make(1).Get;
  Core.Print(1000);
  Core.Print(Make(2).Get());
  Core.Print(1001);
  return 0;
}
