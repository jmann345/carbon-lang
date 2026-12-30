// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a null pointer that a C++ conversion function returns becomes a Carbon `T*`, which is never null
// EXPECT-STDOUT:
//   0
//   0
//
// A Carbon `T*` is never null. An error at the conversions is right too, because
// the conversion function doesn't return a `_Nonnull` pointer.

import Core library "io";
import Cpp inline '''c++
struct Named { int id = 5; };
struct Priced { int cents = 9; };
struct Item : Named, Priced {};
struct ItemPtr {
  Item* item;
  operator Item*() const { return item; }
};
inline ItemPtr NoItem() { return ItemPtr{nullptr}; }
inline int IsNull(const void* p) { return p == nullptr; }
''';

fn Run() {
  let item: Cpp.Item* = Cpp.NoItem();
  Core.Print(Cpp.IsNull(item));
  // Another conversion, to a base class.
  let priced: Cpp.Priced* = Cpp.NoItem();
  Core.Print(Cpp.IsNull(priced));
}
