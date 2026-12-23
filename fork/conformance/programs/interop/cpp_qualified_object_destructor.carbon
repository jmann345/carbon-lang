// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   6
//   5
//   4
//   4
//   3
//   2
//   1
//   2
//   13
//   12
//   11
//   3
//   21
//
// A C++ object of type `const T` or `partial T` is destroyed by the destructor
// of `T`, called once: as a variable, as a field, as an element, and as the base
// of an object that has such a type (docs/design/values.md, "`Core.Destroy`" and
// "`Core.SubobjectDestroy`"). Each destructor prints the number of its object.

import Core library "io";
import Cpp inline '''
#include <cstdio>
struct Item {
  int id;
  explicit Item(int id) : id(id) {}
  Item(const Item&) = delete;
  ~Item() { printf("%d\\n", id); }
};
struct VirtualItem {
  int id;
  explicit VirtualItem(int id) : id(id) {}
  VirtualItem(const VirtualItem&) = delete;
  virtual ~VirtualItem() { printf("%d\\n", id); }
};
''';

base class HasItem { var item: Cpp.Item; }
class Derived { extend base: Cpp.VirtualItem; var item: const Cpp.Item; }

fn Variables() {
  var unused a: const Cpp.Item = Cpp.Item.Item(1);
  var unused b: partial Cpp.Item = Cpp.Item.Item(2);
  var unused c: const (partial Cpp.VirtualItem) =
      Cpp.VirtualItem.VirtualItem(3);
  var unused d: (const Cpp.Item, partial Cpp.Item) =
      (Cpp.Item.Item(4), Cpp.Item.Item(4));
  var unused e: const HasItem = {.item = Cpp.Item.Item(5)};
  var unused f: partial HasItem = {.item = Cpp.Item.Item(6)};
  Core.Print(1);
}

fn MakeDerived() -> Derived {
  return {.base = Cpp.VirtualItem.VirtualItem(12), .item = Cpp.Item.Item(13)};
}

fn Bases() {
  var unused a: const Cpp.Item = Cpp.Item.Item(11);
  var unused b: const Derived = MakeDerived();
  Core.Print(2);
}

class Box(T: Core.Destroy) { var value: partial T; }

fn Generic() {
  var unused a: Box(Cpp.Item) = {.value = Cpp.Item.Item(21)};
  Core.Print(3);
}

fn Run() -> i32 {
  Variables();
  Bases();
  Generic();
  return 0;
}
