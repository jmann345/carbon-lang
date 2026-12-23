// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   made
//   made
//   6
//   6
//
// All C++ objects at namespace scope are constructed before the Carbon variables
// of the file are initialized. This holds for each kind of object, although the
// compiler puts their constructors into different sections of the object file:
// `entry` belongs to this file alone, because `Local` does, and `first` can be
// defined in other files too. C++ does not say which of the two comes first.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
struct Counter {
  explicit Counter(int start) : value(start) {
    std::puts("made");
  }
  int value;
};
template <typename T> struct Registrar { static Counter entry; };
template <typename T> Counter Registrar<T>::entry(5);
namespace { struct Local {}; }
template struct Registrar<Local>;
inline Counter first(6);
''';

var total: i32 = Cpp.first.value;

fn Run() -> i32 {
  Core.Print(total);
  Core.Print(Cpp.first.value);
  return 0;
}
