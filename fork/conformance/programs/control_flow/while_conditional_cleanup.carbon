// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   19
//   -9
//   90
//   101
//   -1
//   10
//   100
//   10
//   103
//   -3
//   99
//
// Object 9 lives through Ready but ends before the body of the if.
// The let keeps object 1 until continue and object 3 until break.
// The middle iteration takes neither arm that creates an object.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(x: Object) -> i32 { return x.id; }
fn Ready(n: i32) -> bool {
  Core.Print(10 + n);
  return n > 0;
}

fn Run() -> i32 {
  var i: i32 = 0;
  while (i < 4) {
    ++i;
    let held: i32 = if i != 2 then Read(Make(i)) else 0;
    if (Ready(if i == 1 then Read(Make(9)) else 0)) {
      Core.Print(90);
    }
    Core.Print(100 + held);
    if (i == 1) { continue; }
    if (i == 3) { break; }
  }
  Core.Print(99);
  return 0;
}
