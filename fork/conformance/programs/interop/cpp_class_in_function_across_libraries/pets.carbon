// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "pets";

import Core library "io";
import Cpp inline '''c++
#ifndef PETS_H_
#define PETS_H_
#include <typeinfo>
template <typename T> int LegsOf(const T& t) { return t.Legs(); }
template <typename T> int Count(const T&) {
  static int n = 0;
  return ++n;
}
template <typename T, typename U> bool SameType(const T& t, const U& u) {
  return typeid(t) == typeid(u);
}
#endif
''';

fn MakeDog() -> auto {
  class Pet {
    fn Legs(unused self) -> i32 { return 4; }
  }
  let dog: Pet = {};
  Core.Print(Cpp.Count(dog));
  return {} as Pet;
}

fn MakeBird() -> auto {
  class Pet {
    fn Legs(unused self) -> i32 { return 2; }
  }
  let bird: Pet = {};
  Core.Print(Cpp.Count(bird));
  return {} as Pet;
}
