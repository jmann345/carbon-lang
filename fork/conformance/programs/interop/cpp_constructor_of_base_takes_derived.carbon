// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH the base of the object is copied, although the base has a constructor for the derived class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   6
//   6
//   6
//
// C++ converts an `Item` to its base `Price` with the constructor that takes an
// `Item`, which is a better match than the copy constructor. That is so for each
// object, also for the result of a conversion function.

import Core library "io";
import Cpp inline '''c++
struct Item;
struct Price {
  int cents = 3;
  Price() {}
  Price(const Item& item);
};
struct Item : Price {
  int count = 2;
};
inline Price::Price(const Item& item) : cents(item.cents * item.count) {}
struct Slot {
  operator Item() const { return Item(); }
};
inline int Cents(Price price) { return price.cents; }
''';

fn Run() -> i32 {
  var a: Cpp.Price = Cpp.Slot.Slot();
  Core.Print(a.cents);
  Core.Print(Cpp.Cents(Cpp.Slot.Slot()));
  var b: Cpp.Price = Cpp.Item.Item();
  Core.Print(b.cents);
  Core.Print(Cpp.Cents(Cpp.Item.Item()));
  return 0;
}
