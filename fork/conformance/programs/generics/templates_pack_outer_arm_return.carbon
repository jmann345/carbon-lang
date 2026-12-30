// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   -11
//   0
//   11
//   -11
//   -91
//   91
//   12
//   -12
//   0
//   12
//   -12
//   0
//   -93
//   93
//   0
//   14
//   -14
//   -94
//   94
//
// The outer binding survives across elements of different types. An early
// return from the expansion ends that binding once, if the owner was made.
// Also check an empty expansion and one that finishes normally.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(x: Object) -> i32 { return x.id; }

interface Num { fn Value(self) -> i32; }
impl i32 as Num { fn Value(self) -> i32 { return self; } }
impl bool as Num { fn Value(self) -> i32 { return if self then 1 else 0; } }

fn Pack[template U: type, ... each T: Num](n: U, take: bool, ... each x: each T)
    -> i32 {
  let outer: i32 = if take then Read(Make(90 + n)) else 0;
  ... if (each x.Value() >= 0) {
    Core.Print(if each x.Value() > 0 then Read(Make(10 + n)) else 0);
    if (each x.Value() > 1) { return outer; }
  }
  return outer;
}

fn Run() -> i32 {
  Core.Print(Pack(1 as i32, true, true, false, 2 as i32, true));
  Core.Print(Pack(2 as i32, false, true, false, 2 as i32, true));
  Core.Print(Pack(3 as i32, true));
  Core.Print(Pack(4 as i32, true, false, true));
  return 0;
}
