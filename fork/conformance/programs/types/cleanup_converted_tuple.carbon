// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   1
//   2
//   -2
//   -1
//   200
//   2
//   1
//   -1
//   -2
//
// A one-element tuple is returned by copy. Its element still requires
// destruction. The conversion at 200 returns the tuple as a unit.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
fn Read(unused x: Object, k: i32) -> i32 { return k; }

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}
fn MakeToken(n: i32) -> Token {
  Core.Print(n);
  return (n + 0) as Token;
}
class Source { var id: i32; }
fn MakeSource(id: i32) -> Source { return {.id = id}; }
fn MakeItem(id: i32) -> (Token,) { return (MakeToken(id),); }
impl Source as Core.ImplicitAs((Token,)) {
  fn Convert(self) -> (Token,) { return MakeItem(self.id); }
}

class Holder { var item: (Token,); var k: i32; }
fn Use(unused h: Holder, unused k: i32) {}

fn Run() -> i32 {
  Core.Print(100);
  Use({.item = MakeItem(1), .k = 5}, Read(Make(2), 7));
  Core.Print(200);
  Use({.item = MakeSource(1), .k = 5}, Read(Make(2), 7));
  return 0;
}
