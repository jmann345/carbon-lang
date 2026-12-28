// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH a call that depends on a template parameter keeps its registration order
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   -3
//   -2
//   -1
//
// The form of class_nested_call_cleanup in a template, where the first argument
// is a delayed action. F-064 leaves the order of delayed actions to later work.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

class Maker {
  fn Make(id: i32) -> Object { return package.Make(id); }
}

fn Read(unused object: Object, value: i32) -> i32 { return value; }
fn Two(unused a: Object, unused b: Object, unused value: i32) {}

fn Nested[template T: type](unused maker: T) {
  Two(T.Make(1), Make(2), Read(Make(3), 4));
}

fn Run() {
  let maker: Maker = {};
  Nested(maker);
}
