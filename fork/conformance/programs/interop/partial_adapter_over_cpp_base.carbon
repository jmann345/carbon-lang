// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH the vtable pointer of a class that extends a C++ class is not stored when an object of an adapter of it is completed, so the object has that of the C++ class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//
// The conversion from `partial Pet` to `Pet` fills in the vtable pointer
// (docs/design/classes.md, "Partial class type"), which is that of `Dog`.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Animal {
  virtual ~Animal() {}
  virtual int Legs() const { return 0; }
};
inline int CountLegs(const Animal& animal) { return animal.Legs(); }
''';

base class Dog {
  extend base: Cpp.Animal;
  override fn Legs(unused self) -> i32 { return 4; }
  fn Make() -> partial Self { return {.base = Cpp.Animal.Animal()}; }
}

base class Pet {
  adapt Dog;
  fn Make() -> partial Self { return Dog.Make() as (partial Self); }
}

fn Run() -> i32 {
  var dog: Dog = Dog.Make();
  Core.Print(Cpp.CountLegs(dog));
  var pet: Pet = Pet.Make();
  Core.Print(Cpp.CountLegs(pet as Dog));
  return 0;
}
