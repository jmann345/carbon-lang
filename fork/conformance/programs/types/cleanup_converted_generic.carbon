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
// The outer literal contains an inner literal. At 200 the conversion of
// the inner field comes from a checked constraint. At 300 the template
// parameter is unused, so the element conversion stays ordinary.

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

class Source { var id: i32; }
fn MakeSource(id: i32) -> Source { return {.id = id}; }
impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object { return Make(self.id); }
}

class Inner { var item: Object; var k: i32; }
class Outer { var inner: Inner; var tag: i32; }
fn Use(unused h: Outer, unused k: i32) {}
fn Checked[T: Core.ImplicitAs(Object)](x: T) {
  Use({.inner = {.item = x, .k = 4}, .tag = 5}, Read(Make(2), 7));
}
fn Template[template T: type](unused t: T) {
  Use({.inner = {.item = MakeSource(1), .k = 4}, .tag = 5},
      Read(Make(2), 7));
}

fn Run() -> i32 {
  Core.Print(100);
  Use({.inner = {.item = Make(1), .k = 4}, .tag = 5}, Read(Make(2), 7));
  Core.Print(200);
  Checked(MakeSource(1));
  Core.Print(300);
  Template(1 as i32);
  return 0;
}
