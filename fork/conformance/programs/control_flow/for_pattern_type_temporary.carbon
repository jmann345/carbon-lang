// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   -100
//   1
//   -100
//   1000
//   0
//   -200
//   1
//   -200
//   1001
//   1002
//   -300
//   -300
//   1003
//   1004
//   0
//   1
//   -500
//   -400
//   1005
//
// docs/design/control_flow/loops.md, "Loop desugaring": the pattern of a `for` is
// matched in each pass that has an element, and in no other. So a temporary that
// it makes, here in the type of a binding, is made and destroyed once in each
// pass, also if the pass ends by `return`. There is none if the range has no
// elements, or if a `?` in the range returns early.

import Core library "io";

class Key {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
eval fn MakeKey(id: i32) -> Key { return {.id = id}; }
eval fn TypeFor(unused key: Key) -> type { return i32; }

fn Let(size: i32) {
  for (n: TypeFor(MakeKey(100)) in Core.Range(size)) { Core.Print(n); }
}
fn Var(size: i32) {
  for (var n: TypeFor(MakeKey(200)) in Core.Range(size)) { Core.Print(n); }
}
fn Return(size: i32) -> i32 {
  for (n: TypeFor(MakeKey(300)) in Core.Range(size)) {
    if (n == 1) { return n; }
  }
  return 7;
}
fn Find() -> Core.Optional(i32) { return Core.Optional(i32).None(); }
fn QuestionInRange() -> Core.Optional(i32) {
  for (n: TypeFor(MakeKey(100)) in Core.Range(Find()?)) { Core.Print(n); }
  return Core.Optional(i32).Some(1);
}

class Pairs {
  impl as Core.Iterate where .ElementType = (i32, i32) and .CursorType = bool {
    fn NewCursor(unused self) -> bool { return false; }
    fn Next(unused self, ref cursor: bool) -> Core.Optional((i32, i32)) {
      if (cursor) { return Core.Optional((i32, i32)).None(); }
      cursor = true;
      return Core.Optional((i32, i32)).Some((0, 1));
    }
  }
}
fn Tuple() {
  for ((n: TypeFor(MakeKey(400)), var m: TypeFor(MakeKey(500))) in {} as Pairs) {
    Core.Print(n);
    Core.Print(m);
  }
}

fn Run() -> i32 {
  Let(2);
  Core.Print(1000);
  Var(2);
  Core.Print(1001);
  Let(0);
  Var(0);
  Core.Print(1002);
  Return(3);
  Core.Print(1003);
  QuestionInRange();
  Core.Print(1004);
  Tuple();
  Core.Print(1005);
  return 0;
}
