// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   -13
//   -3
//   23
//   -23
//   -15
//   -5
//   -35
//   -91
//   35
//   -1
//   -91
//   91
//   -91
//   91
//
// The right operand of `and` runs only on the taken branch. Its temporary
// dies before the left operand's. The outer binding lasts until its scope
// ends, even when the statement returns early.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(object: Object) -> i32 { return object.id; }

fn Pack[template T: type](x: T, ... each id: i32) -> i32 {
  let outer: i32 = Read(Make(90 + x));
  ... if ((Read(Make(each id + x)) > 1) and
          (Read(Make(10 + each id + x)) > 11)) {
    if (each id > 3) { return Read(Make(30 + each id + x)); }
    Core.Print(Read(Make(20 + each id + x)));
  }
  return outer;
}

fn Run() -> i32 {
  Core.Print(Pack(1 as i32, 0, 2, 4, 6));
  Core.Print(Pack(1 as i32, 0));
  Core.Print(Pack(1 as i32));
  return 0;
}
