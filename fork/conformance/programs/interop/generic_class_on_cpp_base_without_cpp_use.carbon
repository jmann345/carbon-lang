// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL lowering stops at a `CHECK` for a generic class that extends a C++ class with virtual functions, if no C++ code uses the specific
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// Clang emits the vtable of such a class, but has no declaration of the specific.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Animal {
  int age;
  explicit Animal(int age) : age(age) {}
  virtual ~Animal() {}
  virtual int Legs() const { return 0; }
};
''';

base class Dog(T: type) {
  extend base: Cpp.Animal;
  var bones: i32;
}

fn Run() {
  var dog: Dog(i32) = {.base = Cpp.Animal.Animal(1), .bones = 2};
  Core.Print(dog.bones);
}
