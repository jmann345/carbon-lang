// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler recurses without end if a C++ template asks, for a field of a class, whether a pointer to this class converts to another type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// The class isn't complete while C++ completes the type of its field. The question
// is answered with no, as in C++.

import Core library "io";
import Cpp;

inline Cpp '''c++
#include <type_traits>
struct Base {};
template <class T>
struct Asks {
  T p;
  char size[std::is_convertible<T, Base*>::value ? 2 : 1];
};
''';

class Node {
  var asks: Cpp.Asks(Node*);
  var n: i32;
}

fn Run() { Core.Print(1); }
