// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   3
//   0
//   0
//
// A present value replaces None both directly and in checked code. Moving the
// bytes of a payload would leave its pointer referring to the old address.

import Core library "io";
import Cpp inline '''c++
inline int live, errors;
struct Item {
  int n;
  Item* self;
  explicit Item(int n) : n(n), self(this) { ++live; }
  Item(const Item& o) : Item(o.n) { if (o.self != &o) ++errors; }
  Item(Item&& o) : Item(o.n) { if (o.self != &o) ++errors; }
  Item& operator=(const Item&) = default;
  ~Item() {
    if (self != this) ++errors;
    --live;
  }
};
''';

fn Set[T: Core.Copy & Core.Destroy](ref slot: Core.Optional(T), value: T) {
  slot = Core.Optional(T).Some(value);
}

fn Use() {
  var src: Cpp.Item = Cpp.Item.Item(3);
  var direct: Core.Optional(Cpp.Item) = Core.Optional(Cpp.Item).None();
  direct = Core.Optional(Cpp.Item).Some(src);
  Core.Print(direct.Get().n);
  var checked: Core.Optional(Cpp.Item) = Core.Optional(Cpp.Item).None();
  Set(ref checked, src);
  Core.Print(checked.Get().n);
  Core.Print(Cpp.live);
}

fn Run() {
  Use();
  Core.Print(Cpp.live);
  Core.Print(Cpp.errors);
}
