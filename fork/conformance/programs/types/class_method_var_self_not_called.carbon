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
//   3
//   -3
//   1002
//   4
//   4
//   -4
//   5
//   5
//   -5
//   1003
//   6
//   -6
//   7
//   -7
//   8
//   8
//   -8
//   1004
//
// A temporary object is destroyed once at the end of its statement
// (docs/design/values.md), also when a method that takes `var self` is named
// on it and not called, with a simple or a compound member access. When the
// method is called, the temporary is its `self`
// (docs/design/expressions/member_access.md) and is not copied, however the
// callee is written. The same holds in a template, on a dependent temporary.

import Core library "io";

class Object {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
  impl as Core.Copy { fn Op(self) -> Self { Core.Print(100 + self.id); return {.id = self.id}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }

fn MakeT(template T: type, id: i32) -> T { Core.Print(id); return {.id = id}; }

fn InTemplate(template T: Core.Destroy) {
  MakeT(T, 6).Get;
  (MakeT(T, 7).Get, 5);
  Core.Print(MakeT(T, 8).Get());
}

fn Run() -> i32 {
  Make(1).Get;
  Core.Print(1000);
  Core.Print(Make(2).Get());
  Core.Print(1001);
  Make(3).(Object.Get);
  Core.Print(1002);
  Core.Print((Make(4).Get)());
  Core.Print(Make(5).(Object.Get)());
  Core.Print(1003);
  InTemplate(Object);
  Core.Print(1004);
  return 0;
}
