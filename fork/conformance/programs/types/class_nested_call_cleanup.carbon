// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   22
//   1222
//   -22
//   -12
//   1
//   -1
//   0
//   3
//   13
//   -13
//   -3
//   1
//
// Make prints each ID, and destruction prints its negative. The nested
// Read finishes before Use converts its first argument. Both objects live
// through the print and should die in reverse order of initialization.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
fn Read(x: Object) -> i32 { return x.id; }
fn Use(x: Object, k: i32) -> i32 { return x.id * 100 + k; }

fn Check(id: i32) {
  if ((Read(Make(id)) > 2) and (Read(Make(id + 10)) < 14)) {
    Core.Print(1);
  } else {
    Core.Print(0);
  }
}

fn Run() -> i32 {
  Core.Print(Use(Make(12), Read(Make(22))));
  Check(1);
  Check(3);
  return 0;
}
