// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -2
//   -1
//   1000
//   3
//   4
//   7
//   -4
//   -3
//   1001
//
// A method named on a tuple literal by a compound member access is bound to
// the tuple. Each object in the literal is destroyed once at the end of the
// statement (docs/design/values.md), whether or not the method is called.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

interface Sums { fn Sum(self) -> i32; }
impl (Object, Object) as Sums {
  fn Sum(self) -> i32 { return self.0.id + self.1.id; }
}

fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }

fn Run() -> i32 {
  (Make(1), Make(2)).(Sums.Sum);
  Core.Print(1000);
  Core.Print((Make(3), Make(4)).(Sums.Sum)());
  Core.Print(1001);
  return 0;
}
