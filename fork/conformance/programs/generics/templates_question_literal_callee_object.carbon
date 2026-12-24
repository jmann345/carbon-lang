// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   1
//   2
//   -2
//   -1
//   6
//   100
//   -9
//
// In a template, a method of an interface can be bound to a tuple or a struct
// literal, and a `?` in the arguments can return early or give its value
// (docs/design/error_handling.md, "Semantics and desugaring").

import Core library "io";

interface Sum { fn Sum(self, k: i32) -> i32; }
impl (i32, i32) as Sum {
  fn Sum(self, k: i32) -> i32 { return self.0 + self.1 + k; }
}
impl {.a: i32, .b: i32} as Sum {
  fn Sum(self, k: i32) -> i32 { return self.a + self.b + k; }
}

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
impl (Object, Object) as Sum {
  fn Sum(unused self, k: i32) -> i32 { return k; }
}

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn OfTuple[template T: type](x: T, id: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some((x, x).(Sum.Sum)(Find(id)?));
}
fn OfStruct[template T: type](x: T, id: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some({.a = x, .b = x}.(Sum.Sum)(Find(id)?));
}
interface Makes { fn New(id: i32) -> Self; }
impl Object as Makes { fn New(id: i32) -> Self { return Make(id); } }
fn OfObjects[template T: type](unused type_of: T*, id: i32)
    -> Core.Optional(i32) {
  return Core.Optional(i32).Some(
      ((T as Makes).New(1), (T as Makes).New(2)).(Sum.Sum)(Find(id)?));
}

fn Show(value: Core.Optional(i32)) {
  if (value.HasValue()) { Core.Print(value.Get()); }
}

fn Run() -> i32 {
  Show(OfTuple(1 as i32, 5));
  Show(OfTuple(1 as i32, 2));
  Show(OfStruct(1 as i32, 6));
  Show(OfStruct(1 as i32, 2));
  var object: Object = {.id = 9};
  Show(OfObjects(&object, 6));
  Core.Print(100);
  return 0;
}
