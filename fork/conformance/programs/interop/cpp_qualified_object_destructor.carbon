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
//   3
//   2
//   1
//   11
//   2
//   12
//   3
//   -13
//   13
//   4
//   23
//   22
//   21
//   5
//   31
//
// A C++ object of type `const T` or `partial T` is destroyed by the destructor
// of `T`, called once: as a variable, a temporary, a parameter, a field, an
// element, in an object that has such a type itself, and in a generic class with
// a `partial` type parameter (docs/design/values.md, "`Core.Destroy`" and
// "`Core.SubobjectDestroy`"). An `impl` of `Core.DestroyImpl` for `T` runs
// first. Each destructor prints the number of its object.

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
struct Logged {
  int id;
  explicit Logged(int id) : id(id) {}
  Logged(const Logged&) = delete;
  ~Logged() { std::printf("%d\\n", id); }
};
''';

impl Cpp.Logged as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-self.id); }
}

fn MakeItem(id: i32) -> partial Cpp.Item { return Cpp.Item.Item(id); }
fn MakeVirtual(id: i32) -> partial Cpp.VirtualItem {
  return Cpp.VirtualItem.VirtualItem(id);
}
fn MakeLogged(id: i32) -> partial Cpp.Logged { return Cpp.Logged.Logged(id); }

class HasItem { var item: partial Cpp.Item; }

fn Variables() {
  var unused a: const Cpp.Item = Cpp.Item.Item(1);
  var unused b: partial Cpp.Item = Cpp.Item.Item(2);
  var unused c: const (partial Cpp.VirtualItem) = MakeVirtual(3);
  // Converting to the class makes no second object.
  var unused d: Cpp.VirtualItem = MakeVirtual(4);
  var unused e: HasItem = {.item = MakeItem(5)};
  var unused f: const HasItem = {.item = MakeItem(6)};
  Core.Print(1);
}

fn Take(var unused item: partial Cpp.VirtualItem) {}
fn TakeAny[T: Core.Destroy](var unused object: T) {}

fn Temporaries() {
  MakeItem(11);
  Core.Print(2);
  Take(MakeVirtual(12));
  Core.Print(3);
  TakeAny(MakeLogged(13));
  Core.Print(4);
}

fn Elements() {
  var unused a: (partial Cpp.Item, array(partial Cpp.Item, 2)) =
      (MakeItem(21), (MakeItem(22), MakeItem(23)));
}

class Box(T: Core.Destroy) { var value: partial T; }

fn Generic() {
  var unused a: Box(Cpp.Item) = {.value = Cpp.Item.Item(31)};
  Core.Print(5);
}

fn Run() -> i32 {
  Variables();
  Temporaries();
  Elements();
  Generic();
  return 0;
}
