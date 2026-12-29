// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -30
//   -3
//   3 destroyed
//   -20
//   -2
//   2 destroyed
//   1 destroyed
//
// The C++ base of a `partial` object is destroyed by its C++ destructor, and so
// is a C++ object of a `const` type.

import Core library "io";
import Cpp library "<cstdio>";

inline Cpp '''
struct Item {
  int id;
  explicit Item(int id) : id(id) {}
  Item(const Item&) = delete;
  ~Item() { std::printf("%d destroyed\\n", id); }
};
''';

base class Shape {
  extend base: Cpp.Item;
  fn Make(id: i32) -> partial Self { return {.base = Cpp.Item.Item(id)}; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.base.id); } }
}

base class Square {
  extend base: Shape;
  var side: i32;
  fn Make(id: i32) -> partial Self {
    return {.base = Shape.Make(id), .side = id * 10};
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.side); } }
}

fn Run() {
  let unused item: const Cpp.Item = Cpp.Item.Item(1);
  var unused square: partial Square = Square.Make(2);
  let unused both: const (partial Square) = Square.Make(3);
}
