// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the outer call registers the earlier literal after Read's argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   1
//   2
//   -2
//   -1
//   101
//   1
//   2
//   -2
//   -1
//   102
//   1
//   2
//   -2
//   -1
//
// The literal is complete before Read's argument is made. The same
// ordering holds for a nested literal and a by-copy element.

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
fn MakeItem(id: i32) -> (Token,) { return (MakeToken(id),); }

class Inner { var item: Object; var k: i32; }
class Outer { var inner: Inner; var tag: i32; }
class Holder { var item: Token; var k: i32; }
class TupleHolder { var item: (Token,); var k: i32; }
fn Use(unused h: Outer, unused k: i32) {}
fn UseToken(unused h: Holder, unused k: i32) {}
fn UseTuple(unused h: TupleHolder, unused k: i32) {}

fn Run() -> i32 {
  Core.Print(100);
  Use({.inner = {.item = Make(1), .k = 4}, .tag = 5}, Read(Make(2), 7));
  Core.Print(101);
  UseToken({.item = MakeToken(1), .k = 5}, Read(Make(2), 7));
  Core.Print(102);
  UseTuple({.item = MakeItem(1), .k = 5}, Read(Make(2), 7));
  return 0;
}
