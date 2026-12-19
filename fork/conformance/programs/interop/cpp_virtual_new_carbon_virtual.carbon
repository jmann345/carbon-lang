// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   4
//   3
//
// A Carbon class that extends a C++ class keeps the C++ vtable layout, and
// also declares a new Carbon virtual function. C++ calls the C++ virtual
// through a C++ base reference, and Carbon calls the new virtual function
// through a base pointer; both must read the object's one vtable pointer the
// same way. Shapes from inherit_carbon_extends_cpp.carbon and
// types/virtual_dispatch.carbon.

import Core library "io";
import Cpp;

inline Cpp '''
struct Animal {
  virtual auto sound() -> int { return 1; }
};

auto SoundOf(Animal& a) -> int { return a.sound(); }
''';

base class Dog {
  extend base: Cpp.Animal;
  override fn sound(unused ref self) -> i32 { return 2; }
  virtual fn Legs(unused self) -> i32 { return 3; }
}

class Puppy {
  extend base: Dog;
  override fn Legs(unused self) -> i32 { return 4; }
}

fn LegsOf(d: Dog*) -> i32 {
  return d->Legs();
}

fn Run() -> i32 {
  var p: Puppy = {.base = {.base = Cpp.Animal.Animal()}};
  Core.Print(Cpp.SoundOf(ref p));
  Core.Print(LegsOf(&p));
  var d: Dog = {.base = Cpp.Animal.Animal()};
  Core.Print(LegsOf(&d));
  return 0;
}
