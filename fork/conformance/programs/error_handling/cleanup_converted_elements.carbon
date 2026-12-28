// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   2
//   1
//   -1
//   -2
//   101
//   2
//   1
//   -1
//   -2
//   102
//   2
//   1
//   -1
//   -2
//   103
//   2
//   1
//   -1
//   -2
//   104
//   2
//   1
//   -1
//   -2
//   105
//   2
//   1
//   -1
//   -2
//   106
//   2
//   1
//   -1
//   -2
//   107
//   2
//   1
//   -1
//   -2
//
// In each call, Read receives object 2 before argument conversion makes
// object 1. The last object initialized must be the first one destroyed.

import Core library "io";
class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }
class Source { var id: i32; }
impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object { return Make(self.id); }
}
fn MakeSource(id: i32) -> Source { return {.id = id}; }
class Inner { var object: Object; var k: i32; }
fn Read(unused x: Object, k: i32) -> i32 { return k; }
fn UseObject(unused x: Object, unused k: i32) {}
fn UseInner(unused x: Inner, unused k: i32) {}
fn UseVar(var unused x: Inner, unused k: i32) {}
fn UseTuple(unused x: (Object, i32), unused k: i32) {}
fn UseArray(unused x: array(Object, 1), unused k: i32) {}
fn UseStruct(unused x: {.a: Object}, unused k: i32) {}
fn Generic[T: type](unused t: T) { UseInner({.object = MakeSource(1), .k = 5}, Read(Make(2), 7)); }
fn Template[template T: type](unused t: T) { UseInner({.object = MakeSource(1), .k = 5}, Read(Make(2), 7)); }
fn Run() -> i32 {
  Core.Print(100);
  UseObject(MakeSource(1), Read(Make(2), 7));
  Core.Print(101);
  UseInner({.object = MakeSource(1), .k = 5}, Read(Make(2), 7));
  Core.Print(102);
  UseVar({.object = MakeSource(1), .k = 5}, Read(Make(2), 7));
  Core.Print(103);
  UseTuple((MakeSource(1), 5), Read(Make(2), 7));
  Core.Print(104);
  UseArray((MakeSource(1),), Read(Make(2), 7));
  Core.Print(105);
  UseStruct({.a = MakeSource(1)}, Read(Make(2), 7));
  Core.Print(106);
  Generic(1 as i32);
  Core.Print(107);
  Template(1 as i32);
  return 0;
}
