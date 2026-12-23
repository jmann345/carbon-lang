// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   21
//   7
//   5
//   1
//   8
//   3
//   5
//   8
//   13
//   5
//   18
//
// A C++ class extends an abstract Carbon class and overrides its `abstract fn`,
// and C++ destroys such objects and those of a Carbon class that extends an
// abstract class. The destructor of the abstract class prints 5 and that of the
// C++ class 7. The destructors of the fields, which print their number, run
// after that of their own class.

import Core library "io";
import Cpp;

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

abstract class Shape {
  var item: Item;
  abstract fn Area(self) -> i32;
  fn Id(self) -> i32 { return self.item.id; }
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(5); } }
}

// Has no destructor of its own.
abstract class Plain {
  var n: i32;
  abstract fn Area(self) -> i32;
}

class Square {
  extend base: Shape;
  var other: Item;
  override fn Area(self) -> i32 { return self.Id() + 1; }
}

inline Cpp '''
#include <cstdio>
#include <memory>
struct Circle : Carbon::Shape {
  int Area() const override { return 21; }
  ~Circle() { printf("7\\n"); }
};
struct Line : Carbon::Plain {
  int Area() const override { return n + 1; }
};
inline void UsePlain() {
  Line line;
  line.n = 41;
  printf("%d\\n", line.Area());
}
inline void UseShape() {
  Circle circle;
  circle.item.id = 1;
  printf("%d\\n", circle.Area());
}
inline int IdInCpp(const Carbon::Shape& shape) { return shape.Id(); }
// Destroys an object that Carbon made.
inline void Destroy(Carbon::Square* _Nonnull square) {
  std::destroy_at(square);
}
''';

fn Run() -> i32 {
  Cpp.UsePlain();
  Cpp.UseShape();
  if (true) {
    var square: Square = {.base = {.item = {.id = 8}}, .other = {.id = 3}};
    Core.Print(Cpp.IdInCpp(square));
  }
  var storage: Core.MaybeUnformed(Square);
  let square: Square* = &storage unsafe as Square*;
  square->base.item.id = 18;
  square->other.id = 13;
  Cpp.Destroy(square);
  return 0;
}
