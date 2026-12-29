// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if a class in a function extends a C++ class with virtual functions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//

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

fn Run() {
  base class Dog {
    extend base: Cpp.Animal;
    var bones: i32;
  }
  var dog: Dog = {.base = Cpp.Animal.Animal(1), .bones = 2};
  Core.Print(dog.bones);
}
