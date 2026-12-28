// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the literal finishes after the second object when a field copy constructs another object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   4
//   1
//   2
//   104
//   -104
//   -1
//   -2
//   -4
//   200
//   4
//   1
//   2
//   -2
//   -1
//   -4
//
// Copying n constructs 104 only after the other arguments have been
// evaluated. If Find returns None, the call never makes that copy.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Object {
      Core.Print(self.id + 100);
      return {.id = self.id + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }
fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

class Box(T: type) {
  var object: Object;
  var k: T;
  fn Take(unused x: Self, unused y: Object, unused k: i32) {}
}
fn Generic[T: Core.Copy & Core.Destroy](n: T, id: i32) -> Core.Optional(i32) {
  Box(T).Take({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}

fn Run() -> i32 {
  Core.Print(100);
  Generic(Make(4), 5);
  Core.Print(200);
  Generic(Make(4), 2);
  return 0;
}
