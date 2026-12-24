// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent non-owning contiguous container mapping (incl. owning->view)
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   123
//   1
//   2
//   3
//   456
//   1
//   2
//   3
//   321
//   123
//   1
//   2
//   3
//   3
//   123
//   456
//   16
//   16
//   16
//   16
//
// C++ and Carbon step over the objects of a class with tail padding in the same
// way, in the storage that either of them makes: a `std::vector`, a `new[]`, a
// `Core.Buf`, an array and a `std::initializer_list`.

import Core library "io";
import Cpp inline '''c++
#include <algorithm>
#include <initializer_list>
#include <span>
#include <vector>
''';

class Item {
  var weight: i64;
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Item { return {.weight = self.weight, .id = self.id}; }
  }
}

fn PrintAll(items: Core.Slice(Item)) {
  for (item: Item in items) { Core.Print(item.id); }
}

inline Cpp '''c++
using Items = std::vector<Carbon::Item>;
inline Items MakeItems() { return {{10, 1}, {20, 2}, {30, 3}}; }
inline int Digits(const Carbon::Item* _Nonnull p, int size) {
  int total = 0;
  for (int i = 0; i < size; ++i) {
    total = total * 10 + p[i].id;
  }
  return total;
}
inline int DigitsOfItems(const Items& items) {
  return Digits(items.data(), items.size());
}
inline int DigitsOfList(std::initializer_list<Carbon::Item> list) {
  return Digits(list.begin(), list.size());
}
inline void Fill(Carbon::Item* _Nonnull p, int size) {
  for (int i = 0; i < size; ++i) {
    p[i] = {100 + i, 1 + i};
  }
}
inline void SortDown(Carbon::Item* _Nonnull p, int size) {
  std::sort(p, p + size, [](const Carbon::Item& a, const Carbon::Item& b) {
    return a.weight > b.weight;
  });
}
inline void Copy(const Carbon::Item* _Nonnull from, Carbon::Item* _Nonnull to,
                 int size) {
  std::copy(from, from + size, to);
}
inline int PrintNewArray() {
  auto* items = new Carbon::Item[3];
  Fill(items, 3);
  Carbon::PrintAll(std::span<Carbon::Item>(items, 3));
  int size = std::span<Carbon::Item>(items, 3).size();
  delete[] items;
  return size;
}
inline int SizeOfItem() { return sizeof(Carbon::Item); }
inline int Distance(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<const char*>(b) - static_cast<const char*>(a);
}
''';

fn Run() -> i32 {
  // Carbon reads the elements of a C++ container without a copy.
  var vector: Cpp.Items = Cpp.MakeItems();
  Core.Print(Cpp.DigitsOfItems(vector));
  let view: Core.Slice(const Item) = vector;
  Core.Print(view[0].id);
  Core.Print(view[1].id);
  Core.Print(view[2].id);

  // C++ reads and fills a Carbon buffer.
  var buffer: Core.Buf(Item) = Core.Buf(Item).Make(3, {.weight = 0, .id = 0});
  buffer.Set(0, {.weight = 40, .id = 4});
  buffer.Set(1, {.weight = 50, .id = 5});
  buffer.Set(2, {.weight = 60, .id = 6});
  Core.Print(Cpp.Digits(buffer.AsSlice().Data(), 3));
  Cpp.Fill(buffer.AsSlice().Data(), 3);
  PrintAll(buffer.AsSlice());

  // C++ sorts and copies the elements of a Carbon array.
  var array1: array(Item, 3) =
      ({.weight = 10, .id = 1}, {.weight = 20, .id = 2}, {.weight = 30, .id = 3});
  Cpp.SortDown(&array1[0], 3);
  Core.Print(array1[0].id * 100 + array1[1].id * 10 + array1[2].id);
  Cpp.Copy(buffer.AsSlice().Data(), &array1[0], 3);
  Core.Print(array1[0].id * 100 + array1[1].id * 10 + array1[2].id);

  Core.Print(Cpp.PrintNewArray());

  Core.Print(Cpp.Digits(&array1[0], 3));
  let a: Item = {.weight = 40, .id = 4};
  let b: Item = {.weight = 50, .id = 5};
  let c: Item = {.weight = 60, .id = 6};
  Core.Print(Cpp.DigitsOfList((a, b, c)));

  Core.Print(Cpp.SizeOfItem());
  Core.Print(Cpp.Distance(&array1[0], &array1[1]));
  Core.Print(Cpp.Distance(&buffer[0], &buffer[1]));
  Core.Print(Cpp.Distance(&view[0], &view[1]));
  return 0;
}
