// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   10
//   21
//   -2
//   -1
//   11
//   20
//   1
//   10
//   20
//   -1
//   2
//   11
//   21
//   -2
//
// Test prints the ID of each right operand that runs. Show prints the two
// results. Only then do the objects die, in reverse order. The calls visit
// both right operands, neither, the first alone and the second alone.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }
fn Test(x: Object) -> bool {
  Core.Print(x.id);
  return x.id == 1;
}

fn Show(a: bool, b: bool) {
  if (a) { Core.Print(10); } else { Core.Print(11); }
  if (b) { Core.Print(20); } else { Core.Print(21); }
}

fn Check(a: bool, b: bool) {
  Show(a and Test(Make(1)), b or Test(Make(2)));
}

fn Run() -> i32 {
  Check(true, false);
  Check(false, true);
  Check(true, true);
  Check(false, false);
  return 0;
}
