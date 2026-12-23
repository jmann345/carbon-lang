// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a C++ conversion function that returns a derived class initializes a value of the second base from the first one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// A C++ class with a conversion function to `Item` is passed by value where a
// base class of `Item` is expected. The value is the `Priced` part of the `Item`,
// as in C++, in a Carbon function and in a C++ one. `Priced` is the second base,
// so it is not at the address of the `Item`.

import Core library "io";
import Cpp inline '''c++
struct Named { int id = 100; };
struct Priced { int cents = 1; };
struct Item : Named, Priced {};
struct Slot {
  operator Item() const { return Item(); }
};
inline int Cents(Priced p) { return p.cents; }
''';

fn Cents(p: Cpp.Priced) -> i32 { return p.cents; }

fn Run() -> i32 {
  var slot: Cpp.Slot = Cpp.Slot.Slot();
  Core.Print(Cents(slot));
  Core.Print(Cpp.Cents(slot));
  return 0;
}
