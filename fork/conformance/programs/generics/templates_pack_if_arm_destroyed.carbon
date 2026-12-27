// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH a delayed action in an arm of an expanded if expression leaves its temporary alive after the statement
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   -12
//   23
//   -23
//
// Each iteration constructs one object, in the selected arm. It should be
// destroyed once the call that takes it by address returns.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Use(object: Object) { Core.Print(object.id); }
fn Make(id: i32) -> Object { return {.id = id}; }

fn Pack[template T: type](x: T, ... each id: i32) {
  ... if (each id > 0) {
    Use(if each id == 1 then Make(each id + x + 10)
        else Make(each id + x + 20));
  }
}

fn Run() -> i32 {
  Pack(1 as i32, 1, 2);
  return 0;
}
