// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new31 new1 new2 copy2 copy1 end2 end1 move2 move1 end0 end0 live3
//   copy2 copy1 end1 end2 move2 move1 end0 end0 live3
//   new3 new4 copy4 copy3 end4 end3 move4 move3 end0 end0 live5
//   copy3 copy4 end3 end4 move3 move4 end0 end0 live5
//   new5 copy5 end5 move5 end0 live6
//   new6 end5 move6 end0 new7 end6 move7 end0 live6
//   end7 end4 end3 end1 end2 live1
//   new1 new2 new3 copy1 end2 end1 move3 move1 end0 end0 live3
//   new4 copy3 end1 end3 move4 move3 end0 end0 live3
//   end3 end4 live1
//   new1 new2 end1 30 live2
//   40 3 live2
//   end2 live1
//   copy31 end31 move31 end0 live1
//
// The right operand reads the old value of the left one, which is destroyed
// after that (docs/design/moves.md). A moved object leaves 0 behind, and one
// that isn't at its own address prints `!`.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <memory>
#include <string>

inline int live = 0;
// Knows its number and its address, and prints what happens to it.
struct Object {
  int n;
  const Object* self = this;
  explicit Object(int n) : n(n) { Print("new"); ++live; }
  Object(const Object& other) : n(other.n) { other.Print("copy"); ++live; }
  Object(Object&& other) : n(other.n) {
    other.Print("move");
    other.n = 0;
    ++live;
  }
  ~Object() { Print("end"); --live; }
  void Print(const char* what) const {
    std::printf("%s%d%s ", what, n, self == this ? "" : "!");
  }
};
using Pointer = std::unique_ptr<Object>;
inline Pointer MakePointer(int n) { return std::make_unique<Object>(n); }
inline std::string Repeat(int n) { return std::string(n, 'x'); }
inline void ShowLength(const std::string& s) {
  std::printf("%d ", static_cast<int>(s.size()));
}
inline void Show(int n) { std::printf("%d ", n); }
inline void Line() { std::printf("live%d\\n", live); }
''';

class Two {
  var a: Cpp.Object;
  var b: Cpp.Object;
}
fn Swapped(p: Two*) -> Two { return {.a = p->b, .b = p->a}; }

class Copied {
  var o: Cpp.Object;
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.o = self.o, .n = self.n + 1}; }
  }
}

class Owners {
  var p: Cpp.Pointer;
  var s: Cpp.std.string;
}

var global: (Cpp.Object, i32) = (Cpp.Object.Object(31), 1);

// The type doesn't depend on the parameter of either function.
fn SetInGeneric[T: type](p: Two*, unused t: T, n: i32) {
  *p = {.a = Cpp.Object.Object(n), .b = p->a};
}
fn SetInTemplate(template T: type, p: T*, n: i32) {
  *p = {.a = Cpp.Object.Object(n), .b = p->a};
}

fn Objects() {
  var t: (Cpp.Object, Cpp.Object) =
      (Cpp.Object.Object(1), Cpp.Object.Object(2));
  t = (t.1, t.0);
  Cpp.Line();
  t = t;
  Cpp.Line();
  var two: Two = {.a = Cpp.Object.Object(3), .b = Cpp.Object.Object(4)};
  two = {.a = two.b, .b = two.a};
  Cpp.Line();
  two = Swapped(&two);
  Cpp.Line();
  var c: Copied = {.o = Cpp.Object.Object(5), .n = 0};
  c = c;
  Cpp.Line();
  var i: i32 = 6;
  while (i < 8) {
    c = {.o = Cpp.Object.Object(i), .n = i};
    i += 1;
  }
  Cpp.Line();
}

fn Generics() {
  var two: Two = {.a = Cpp.Object.Object(1), .b = Cpp.Object.Object(2)};
  SetInGeneric(&two, 0 as i32, 3);
  Cpp.Line();
  SetInTemplate(Two, &two, 4);
  Cpp.Line();
}

fn Library() {
  var o: Owners = {.p = Cpp.MakePointer(1), .s = Cpp.Repeat(30)};
  o = {.p = Cpp.MakePointer(2), .s = o.s};
  Cpp.ShowLength(o.s);
  Cpp.Line();
  var t: (Cpp.std.string, i32, Cpp.std.string) =
      (Cpp.Repeat(3), 0, Cpp.Repeat(40));
  t = (t.2, 0, t.0);
  Cpp.ShowLength(t.0);
  Cpp.ShowLength(t.2);
  Cpp.Line();
}

fn Run() {
  Objects();
  Cpp.Line();
  Generics();
  Cpp.Line();
  Library();
  Cpp.Line();
  global = (global.0, 2);
  Cpp.Line();
}
