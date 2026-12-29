// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a struct has an object of a class of another library that extends a C++ class with virtual functions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   8
//

import Core library "io";
import Cpp inline '''c++
#ifndef ANIMAL
#define ANIMAL
struct Animal {
  int age;
  explicit Animal(int age) : age(age) {}
  virtual ~Animal() {}
  virtual int Legs() const { return 0; }
};
inline int Legs(const Animal& animal) { return animal.Legs(); }
#endif
''';
import library "dog";

fn Run() {
  var parts: {.base: Dog, .k: i32} = {.base = Dog.Make(1), .k = 7};
  Core.Print(CountLegs(parts.base));
  Core.Print(parts.base.age + parts.k);
}
