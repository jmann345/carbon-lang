// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   124
//   -4
//   -2
//   -1
//   184
//   -4
//   -1
//   134
//   -4
//   -3
//   -1
//   -8
//
// Only the selected arm runs. Each Read borrows an object and returns an
// integer. The call uses all three integers before any temporary dies.
// The named object 8 belongs to Run and outlives all three calls.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(x: Object) -> i32 { return x.id; }
fn Show(a: i32, b: i32, c: i32) { Core.Print((100 * a) + (10 * b) + c); }

fn Choose(outer: bool, inner: bool, named: Object) {
  Show(Read(Make(1)),
       if outer then (if inner then Read(Make(2)) else Read(named))
                else Read(Make(3)),
       Read(Make(4)));
}

fn Run() -> i32 {
  var named: Object = Make(8);
  Choose(true, true, named);
  Choose(true, false, named);
  Choose(false, true, named);
  return 0;
}
