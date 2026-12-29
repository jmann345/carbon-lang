// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "dog";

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

base class Dog {
  extend base: Cpp.Animal;
  override fn Legs(unused self) -> i32 { return 4; }

  fn Make(age: i32) -> partial Self {
    return ({.base = Cpp.Animal.Animal(age)} as Self) as (partial Self);
  }
}

fn CountLegs(dog: Dog) -> i32 { return Cpp.Legs(dog); }
