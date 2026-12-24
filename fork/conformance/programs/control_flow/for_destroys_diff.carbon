// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
//
// What a `for` destroys, and when, for each way out of the loop: the end of the
// range, an empty range, `break`, `continue`, `return` and `?`. An object prints
// its id when it is made, and minus that when it is destroyed. A copy has the id
// of its source plus 100. The C++ version writes each loop as
// docs/design/control_flow/loops.md desugars it. The variables of a pass are
// destroyed at its end, and then the element that they were initialized from.
// The cursor and the range are destroyed after the last pass.

import Core library "io";

class Object {
  var id: i32;
  fn Make(id: i32) -> Self {
    Core.Print(id);
    return {.id = id};
  }
  impl as Core.Copy { fn Op(self) -> Self { return Self.Make(self.id + 100); } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

class Cursor {
  var at: i32;
  var object: Object;
}

class Objects {
  var size: i32;
  var object: Object;
  impl as Core.Iterate
      where .ElementType = Object and .CursorType = Cursor {
    fn NewCursor(unused self) -> Cursor {
      return {.at = 0, .object = Object.Make(20)};
    }
    fn Next(self, ref cursor: Cursor) -> Core.Optional(Object) {
      if (cursor.at == self.size) { return Core.Optional(Object).None(); }
      ++cursor.at;
      return Core.Optional(Object).Some(Object.Make(cursor.at));
    }
  }
}
fn MakeObjects(size: i32) -> Objects {
  return {.size = size, .object = Object.Make(10)};
}

class Pairs {
  var size: i32;
  impl as Core.Iterate
      where .ElementType = (Object, Object) and .CursorType = i32 {
    fn NewCursor(unused self) -> i32 { return 0; }
    fn Next(self, ref cursor: i32) -> Core.Optional((Object, Object)) {
      if (cursor == self.size) {
        return Core.Optional((Object, Object)).None();
      }
      ++cursor;
      return Core.Optional((Object, Object))
          .Some((Object.Make(cursor), Object.Make(cursor + 50)));
    }
  }
}

fn Find(id: i32) -> Core.Optional(i32) {
  if (id == 4) { return Core.Optional(i32).None(); }
  return Core.Optional(i32).Some(id);
}

fn Var(size: i32, way: i32) -> Core.Optional(i32) {
  for (var object: Object in MakeObjects(size)) {
    if (object.id == 202) {
      if (way == 1) { break; }
      if (way == 2) { continue; }
      if (way == 3) { return Core.Optional(i32).Some(1); }
      Find(way)?;
    }
    Core.Print(1000);
  }
  Core.Print(1001);
  return Core.Optional(i32).None();
}

fn Let(size: i32, way: i32) -> Core.Optional(i32) {
  for (object: Object in MakeObjects(size)) {
    if (object.id == 202) {
      if (way == 1) { break; }
      if (way == 2) { continue; }
      if (way == 3) { return Core.Optional(i32).Some(1); }
      Find(way)?;
    }
    Core.Print(1000);
  }
  Core.Print(1001);
  return Core.Optional(i32).None();
}

fn Template[template T: type](unused type_of: T*, size: i32, way: i32)
    -> Core.Optional(i32) {
  for (var object: T in MakeObjects(size)) {
    if (object.id == 202) {
      if (way == 1) { break; }
      if (way == 2) { continue; }
      if (way == 3) { return Core.Optional(i32).Some(1); }
      Find(way)?;
    }
    Core.Print(1000);
  }
  Core.Print(1001);
  return Core.Optional(i32).None();
}

fn Generic[R: Core.Iterate](range: R, way: i32) -> Core.Optional(i32) {
  var pass: i32 = 0;
  for (var unused object: R.(Core.Iterate.ElementType) in range) {
    ++pass;
    if (pass == 2) {
      if (way == 1) { break; }
      if (way == 2) { continue; }
      if (way == 3) { return Core.Optional(i32).Some(1); }
      Find(way)?;
    }
    Core.Print(1000);
  }
  Core.Print(1001);
  return Core.Optional(i32).None();
}

fn Nested(way: i32) -> Core.Optional(i32) {
  for (var unused outer: Object in MakeObjects(2)) {
    for ((var x: Object, var unused y: Object) in {.size = 2} as Pairs) {
      if (x.id == 302) {
        if (way == 1) { break; }
        if (way == 2) { continue; }
        if (way == 3) { return Core.Optional(i32).Some(1); }
        Find(way)?;
      }
      Core.Print(1000);
    }
    for (var (unused x: Object, unused y: Object) in {.size = 0} as Pairs) {}
    Core.Print(1001);
  }
  return Core.Optional(i32).None();
}

fn Array() {
  var objects: array(Object, 2) = (Object.Make(1), Object.Make(2));
  for (var unused object: Object in objects) { Core.Print(1000); }
}

fn Run() -> i32 {
  var type_of: Object = {.id = 0};
  var way: i32 = 0;
  while (way <= 4) {
    Core.Print(2000 + way);
    Var(3, way);
    Core.Print(3000 + way);
    Let(3, way);
    Core.Print(4000 + way);
    Template(&type_of, 3, way);
    Core.Print(5000 + way);
    Generic(MakeObjects(3), way);
    Core.Print(6000 + way);
    Nested(way);
    ++way;
  }
  Core.Print(7000);
  Var(0, 0);
  Let(0, 0);
  Template(&type_of, 0, 0);
  Generic(MakeObjects(0), 0);
  Array();
  return 0;
}
