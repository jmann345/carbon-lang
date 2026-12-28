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
//   103
//   1
//   2
//   -2
//   -1
//   104
//   1
//   2
//   -2
//   -1
//   200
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
//   103
//   1
//   2
//   -2
//   -1
//   104
//   1
//   2
//   -2
//   -1
//
// Copying an integer or Optional(i32) field leaves the order of objects
// 1 and 2 unchanged, including in a checked generic and on early return.

import Core library "io";
class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }
fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}
class Box(T: type) {
  var object: Object;
  var k: T;
  fn Take(unused x: Self, unused y: Object, unused k: i32) {}
  fn TakeVar(var unused x: Self, unused y: Object, unused k: i32) {}
}
class Wide { var object: Object; var k: Core.Optional(i32); }
fn UseWide(unused x: Wide, unused y: Object, unused k: i32) {}
fn UseWideVar(var unused x: Wide, unused y: Object, unused k: i32) {}
fn Concrete(n: i32, id: i32) -> Core.Optional(i32) {
  Box(i32).Take({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn Generic[T: Core.Copy & Core.Destroy](n: T, id: i32) -> Core.Optional(i32) {
  Box(T).Take({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn GenericVar[T: Core.Copy & Core.Destroy](n: T, id: i32) -> Core.Optional(i32) {
  Box(T).TakeVar({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn Opt(n: Core.Optional(i32), id: i32) -> Core.Optional(i32) {
  UseWide({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn OptVar(n: Core.Optional(i32), id: i32) -> Core.Optional(i32) {
  UseWideVar({.object = Make(1), .k = n}, Make(2), Find(id)?);
  return Core.Optional(i32).None();
}
fn Common(id: i32) {
  Core.Print(100); Concrete(5, id);
  Core.Print(101); Generic(5 as i32, id);
  Core.Print(102); GenericVar(5 as i32, id);
  Core.Print(103); Opt(Core.Optional(i32).Some(5), id);
  Core.Print(104); OptVar(Core.Optional(i32).Some(5), id);
}
fn Run() -> i32 {
  Common(5);
  Core.Print(200);
  Common(2);
  return 0;
}
