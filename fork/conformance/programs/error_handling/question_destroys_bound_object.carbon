// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH the object that the callee of a call through a compound member access holds is not destroyed when `?` in the arguments returns early
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -2
//   -1
//   100
//   1
//   -1
//   101
//   1
//   -1
//   102
//   1
//   2
//   -2
//   -1
//   9
//   -9
//   103
//   1
//   2
//   -2
//   -1
//   0
//
// The callee of a call through a compound member access, as in
// `Make(1).(Uses.Use)(...)`, holds the object. When a `?` in the arguments
// returns early, that object is destroyed too: in a function, in a checked
// generic, in a template, and in a literal that is returned. The last call
// succeeds, and destroys the object only once.

import Core library "io";

interface Uses {
  fn Make(id: i32) -> Self;
  fn Use(self, other: Self, k: i32) -> i32;
  fn Get(self, k: i32) -> i32;
}

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn MakeObject(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
impl Object as Uses {
  fn Make(id: i32) -> Self { return MakeObject(id); }
  fn Use(unused self, unused other: Self, k: i32) -> i32 { return k; }
  fn Get(unused self, k: i32) -> i32 { return k; }
}

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Function(id: i32) -> Core.Optional(i32) {
  let k: i32 = MakeObject(1).(Uses.Use)(MakeObject(2), Find(id)?);
  return Core.Optional(i32).Some(k);
}
fn Generic[T: Uses & Core.Destroy](unused type_of: T*) -> Core.Optional(i32) {
  let k: i32 = T.Make(1).(Uses.Get)(Find(3)?);
  return Core.Optional(i32).Some(k);
}
fn Template[template T: Uses & Core.Destroy](unused type_of: T*)
    -> Core.Optional(i32) {
  let k: i32 = T.Make(1).(Uses.Get)(Find(3)?);
  return Core.Optional(i32).Some(k);
}

class Outcome {
  var object: Object;
  var k: i32;
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(i32, ());
  fn FromBreak(unused b: ()) -> Self { return {.object = MakeObject(9), .k = 0}; }
}
fn Returned() -> Outcome {
  return {.object = MakeObject(1), .k = MakeObject(2).(Uses.Get)(Find(3)?)};
}

fn CallGenerics(object: Object*) {
  Core.Print(100);
  Generic(object);
  Core.Print(101);
  Template(object);
  Core.Print(102);
}

fn Run() -> i32 {
  var object: Object = {.id = 0};
  Function(3);
  CallGenerics(&object);
  Returned();
  Core.Print(103);
  Function(4);
  return 0;
}
