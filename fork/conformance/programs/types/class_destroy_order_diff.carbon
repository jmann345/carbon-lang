// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
//
// Objects are destroyed in the reverse order of their initialization, as in C++
// (docs/design/values.md, "Core.SubobjectDestroy", has that rule for fields).
// So an object that is initialized from a literal is destroyed before the
// temporaries that the elements of the literal were converted from. It can refer
// to them: a `Cpp.View` keeps a pointer to the `Cpp.Text` that it was made from.
// `MakeSource` and a destructor print the number of the object, the destructor a
// negative one. Differential pair: class_destroy_order_diff.diff.cpp computes
// the expected lines with the same objects in C++17 (no EXPECT-STDOUT).

import Core library "io";
import Cpp inline '''
#include <cstdio>
#include <string>
struct Text {
  std::string s;
  explicit Text(int n) : s(std::string(40, 'a') + std::to_string(n)) {}
  ~Text() { s = "destroyed"; }
};
struct View {
  const Text* text;
  int padding = 0;
  View(const Text& text) : text(&text) {}
  View(const View&) = default;
  ~View() { puts(text->s.c_str()); }
};
inline Text MakeText(int n) { return Text(n); }
''';

class Source {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
class Part {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id - 1000); } }
}
impl Source as Core.ImplicitAs(Part) {
  fn Convert(self) -> Part { return {.id = self.id}; }
}
fn MakeSource(id: i32) -> Source {
  Core.Print(id);
  return {.id = id};
}

class First { var part: Part; var n: i32; }
class Second { var n: i32; var part: Part; }
class Nested { var first: First; var second: Second; }
class Views { var a: Cpp.View; var b: Cpp.View; }

fn OfFirst(var x: First) { Core.Print(x.n); }
fn OfSecond(var x: Second) { Core.Print(x.n); }
fn OfNested(var x: Nested) { Core.Print(x.first.n + x.second.n); }
fn OfTuple(var x: (Part, Part)) { Core.Print(x.0.id + x.1.id); }
fn OfArray(var x: array(Part, 2)) { Core.Print(x[0].id + x[1].id); }
fn OfPart(var x: Part) { Core.Print(x.id); }
fn OfValue(x: First) { Core.Print(x.n); }
fn OfViews(var unused x: Views) { Core.Print(1); }

class Object {
  var n: i32;
  fn Method(self, var x: First) { Core.Print(self.n + x.n); }
}

fn Parameters() {
  OfFirst({.part = MakeSource(1), .n = 100});
  OfSecond({.n = 200, .part = MakeSource(2)});
  OfNested({.first = {.part = MakeSource(3), .n = 100},
            .second = {.n = 200, .part = MakeSource(4)}});
  OfTuple((MakeSource(5), MakeSource(6)));
  OfArray((MakeSource(7), MakeSource(8)));
  OfPart(MakeSource(11));
  OfValue({.part = MakeSource(12), .n = 100});
  let object: Object = {.n = 300};
  object.Method({.part = MakeSource(13), .n = 100});
  OfViews({.a = Cpp.MakeText(14), .b = Cpp.MakeText(15)});
}

fn Result(id: i32) -> Nested {
  return {.first = {.part = MakeSource(id), .n = 1},
          .second = {.n = 2, .part = MakeSource(id + 1)}};
}

// Nothing follows these variables in their scopes, because the temporaries of a
// declaration live as long as its variable in Carbon.
fn Variables() {
  if (true) {
    var unused a: Nested = {.first = {.part = MakeSource(20), .n = 1},
                            .second = {.n = 2, .part = MakeSource(21)}};
  }
  if (true) {
    var unused a: array(Part, 2) = (MakeSource(22), MakeSource(23));
  }
  if (true) {
    var unused a: Nested = Result(24);
  }
}

class Cursor { var part: Part; var i: i32; }
class Counter {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  extend impl as Core.Iterate
      where .ElementType = i32 and .CursorType = Cursor {
    fn NewCursor(self) -> Cursor {
      return {.part = MakeSource(self.id + 1), .i = 0};
    }
    fn Next(unused self, ref cursor: Cursor) -> Core.Optional(i32) {
      if (cursor.i == 2) { return Core.Optional(i32).None(); }
      cursor.i += 1;
      return Core.Optional(i32).Some(cursor.i);
    }
  }
}
fn MakeCounter(id: i32) -> Counter { return {.id = id}; }

fn Loop() {
  for (i: i32 in MakeCounter(30)) {
    OfFirst({.part = MakeSource(40 + i), .n = i});
  }
}

fn Template[template T: Core.Copy, template R: type](n: T, range: R) {
  OfFirst({.part = MakeSource(51), .n = n});
  OfSecond({.n = n, .part = MakeSource(52)});
  let object: Object = {.n = n};
  object.Method({.part = MakeSource(53), .n = n});
  for (i: i32 in range) {
    OfFirst({.part = MakeSource(60 + i), .n = n});
  }
  var unused a: Second = {.n = n, .part = MakeSource(54)};
}

fn Run() -> i32 {
  Parameters();
  Variables();
  Loop();
  Template(5 as i32, MakeCounter(70));
  Template(6 as i16, MakeCounter(80));
  return 0;
}
