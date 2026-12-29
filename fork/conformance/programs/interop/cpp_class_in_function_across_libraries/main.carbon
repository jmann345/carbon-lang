// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//   2
//   3
//   4
//   2
//   1
//   0
//
// Two functions of a library each declare a class of the same name, and return
// an object of it. C++ code in both files counts the objects of each class. The
// class is one type in both files, and so has one counter, and the two classes
// are different types.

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
import library "pets";

fn Run() -> i32 {
  let dog: auto = MakeDog();
  let bird: auto = MakeBird();
  Core.Print(Cpp.Count(dog));
  Core.Print(Cpp.Count(bird));
  Core.Print(Cpp.Count(dog));
  Core.Print(Cpp.LegsOf(dog));
  Core.Print(Cpp.LegsOf(bird));
  Core.Print(if Cpp.SameType(dog, dog) then 1 else 0);
  Core.Print(if Cpp.SameType(dog, bird) then 1 else 0);
  return 0;
}
