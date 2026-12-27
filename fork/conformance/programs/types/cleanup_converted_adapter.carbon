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
//   300
//   2
//   1
//   -1
//   -2
//
// Token is passed by copy but has a destructor. At 100 the literal already
// contains it. At 200 and 300 the conversion constructs it after Read's
// argument. The Token lives in Holder's storage in all three calls.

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
impl Source as Core.ImplicitAs(Token) {
  fn Convert(self) -> Token { return MakeToken(self.id); }
}

class Holder { var item: Token; var k: i32; }
fn Use(unused h: Holder, unused k: i32) {}
fn UseVar(var unused h: Holder, unused k: i32) {}

fn Run() -> i32 {
  Core.Print(100);
  Use({.item = MakeToken(1), .k = 5}, Read(Make(2), 7));
  Core.Print(200);
  Use({.item = MakeSource(1), .k = 5}, Read(Make(2), 7));
  Core.Print(300);
  UseVar({.item = MakeSource(1), .k = 5}, Read(Make(2), 7));
  return 0;
}
