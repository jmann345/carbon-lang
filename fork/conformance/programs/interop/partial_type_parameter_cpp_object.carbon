// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//   2
//   1
//
// An object of type `partial T` in a generic is destroyed by the destructor of
// the C++ class that is `T`, once, also if `T` is `const` or `partial` itself
// (docs/design/values.md, "`Core.Destroy`").

import Core library "io";
import Cpp library "<cstdio>";

inline Cpp '''
struct Item {
  int id;
  explicit Item(int id) : id(id) {}
  Item(const Item&) = delete;
  ~Item() { std::printf("%d\\n", id); }
};
struct VirtualItem {
  int id;
  explicit VirtualItem(int id) : id(id) {}
  VirtualItem(const VirtualItem&) = delete;
  virtual ~VirtualItem() { std::printf("%d\\n", id); }
};
''';

class Box(T: Core.Destroy) { var value: partial T; }

fn Run() {
  var unused a: Box(Cpp.Item) = {.value = Cpp.Item.Item(1)};
  var unused b: Box(const Cpp.VirtualItem) =
      {.value = Cpp.VirtualItem.VirtualItem(2)};
  var unused c: Box(partial Cpp.Item) = {.value = Cpp.Item.Item(3)};
  Core.Print(1);
}
