// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "zoo";

import Cpp inline '''c++
#ifndef ANIMAL_H_
#define ANIMAL_H_
struct Animal {
  virtual ~Animal() {}
  virtual int Legs() const { return 0; }
};
template <typename T> struct Box {
  explicit Box(const T& value) : value(value) {}
  T value;
};
template <typename T> bool IsNull(T* p) { return p == nullptr; }
inline int LegsOf(const Animal& animal) { return animal.Legs(); }
#endif
''';

class Dog {
  extend base: Cpp.Animal;
  override fn Legs(unused self) -> i32 { return 4; }
}

class Zoo {
  extend base: Cpp.Animal;
  class Ticket { var price: i32; }
  override fn Legs(unused self) -> i32 { return 400; }
}

fn LegsOfDog(dog: Dog*) -> i32 { return Cpp.LegsOf(*dog); }
fn LegsOfZoo(zoo: Zoo*) -> i32 { return Cpp.LegsOf(*zoo); }
