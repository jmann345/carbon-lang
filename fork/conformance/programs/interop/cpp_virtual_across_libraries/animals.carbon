// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The library unit: a Carbon class that extends a C++ class, overrides its
// virtual function and declares a new Carbon virtual function. Directives
// live in main.carbon.

library "animals";

import Cpp;

inline Cpp '''
struct Animal {
  virtual auto sound() -> int { return 1; }
};

inline auto SoundOf(Animal& a) -> int { return a.sound(); }
''';

base class Dog {
  extend base: Cpp.Animal;
  override fn sound(unused ref self) -> i32 { return 2; }
  virtual fn Legs(unused self) -> i32 { return 3; }
}

fn MakeAnimal() -> Cpp.Animal {
  return Cpp.Animal.Animal();
}

fn SoundOfDog(d: Dog*) -> i32 {
  return Cpp.SoundOf(ref *d);
}

fn LegsOf(d: Dog*) -> i32 {
  return d->Legs();
}
