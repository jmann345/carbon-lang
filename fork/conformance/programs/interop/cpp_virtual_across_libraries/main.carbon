// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//
// A class in another library extends the Carbon class `Dog` from
// animals.carbon, whose root is the C++ class `Animal`, and overrides both
// the C++ virtual function and `Dog`'s Carbon virtual function. C++ code in
// animals.carbon calls `sound` through an `Animal&`, and Carbon code there
// calls `Legs` through a `Dog*`, so both read the vtable that this library
// builds for `Puppy`.

import Core library "io";
import library "animals";

class Puppy {
  extend base: Dog;
  override fn sound(unused ref self) -> i32 { return 5; }
  override fn Legs(unused self) -> i32 { return 6; }
}

fn Run() -> i32 {
  var p: Puppy = {.base = {.base = MakeAnimal()}};
  Core.Print(SoundOfDog(&p));
  Core.Print(LegsOf(&p));
  return 0;
}
