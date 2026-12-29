// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   400
//   4
//
// The first use in C++ of a class of another library doesn't need the complete
// class: C++ gets an object of a member class of `Zoo`, and a pointer to a
// `Dog`. After that, Carbon makes objects of both classes, which need the
// virtual table of the complete class.

import Core library "io";
import Cpp;
import library "zoo";

fn IsNull(dog: Dog*) -> bool { return Cpp.IsNull(dog); }

fn Run() -> i32 {
  let box: Cpp.Box(Zoo.Ticket) = Cpp.Box(Zoo.Ticket).Box({.price = 7});
  Core.Print(box.value.price);
  var zoo: Zoo = {.base = Cpp.Animal.Animal()};
  Core.Print(LegsOfZoo(&zoo));
  var dog: Dog = {.base = Cpp.Animal.Animal()};
  if (not IsNull(&dog)) { Core.Print(LegsOfDog(&dog)); }
  return 0;
}
