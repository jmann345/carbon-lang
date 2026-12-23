// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   25004
//   7023
//   25004
//   -300
//   5
//   4
//   -100
//   3
//   -1
//   0
//   1071
//   99052
//   -400
//   52
//   -100
//   51
//   -1
//   0
//
// Two `abstract` Carbon classes extend a C++ class with a virtual destructor. A
// Carbon class and a C++ class extend the second one. Each destructor runs once,
// from the derived class to the base, and the fields of a class are destroyed
// after its destructor, in reverse order (docs/design/values.md,
// "`Core.SubobjectDestroy`"). Carbon and C++ find each override.

import Core library "io";
import Cpp;
class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}
inline Cpp '''
#include <cstdio>
struct Root {
  int r = 1;
  Root() {}
  virtual ~Root() { printf("%d\\n", -r); }
  virtual int Id() const { return 1; }
  virtual int Two() const { return 2; }
};
''';
abstract class Shape {
  extend base: Cpp.Root;
  var item: Item;
  abstract fn Area(self) -> i32;
  abstract fn Name(self) -> i32;
  override fn Two(self) -> i32 { return 20 + self.item.id; }
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(-100); } }
}
abstract class Mid {
  extend base: Shape;
  var other: Item;
  override fn Name(self) -> i32 { return self.other.id; }
}
class Square {
  extend base: Mid;
  var side: Item;
  override fn Area(self) -> i32 { return self.side.id * self.side.id; }
  override fn Id(unused self) -> i32 { return 7; }
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(-300); } }
}
inline Cpp '''
struct Disc : Carbon::Mid {
  Disc() {}
  ~Disc() { printf("%d\\n", -400); }
  int Area() const override { return 99; }
};
inline int All(const Root& r) { return r.Id() * 1000 + r.Two(); }
inline int AreaCpp(const Carbon::Shape& r) { return r.Area() * 1000 + r.Name(); }
inline void MakeDisc() {
  Disc d;
  d.item.id = 51; d.other.id = 52;
  printf("%d\\n", All(d));
  printf("%d\\n", AreaCpp(d));
}
''';
fn AreaOf(s: Shape*) -> i32 { return s->Area() * 1000 + s->Name(); }
fn Run() -> i32 {
  if (true) {
    var s: Square = {.base = {.base = {.base = Cpp.Root.Root(), .item = {.id = 3}},
                              .other = {.id = 4}}, .side = {.id = 5}};
    Core.Print(AreaOf(&s));
    Core.Print(Cpp.All(s));
    Core.Print(Cpp.AreaCpp(s));
  }
  Core.Print(0);
  Cpp.MakeDisc();
  Core.Print(0);
  return 0;
}
