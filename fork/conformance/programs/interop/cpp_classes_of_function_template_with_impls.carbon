// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when the classes in two specializations of a C++ function template each have an `impl` of one interface
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// The functions of the two `impl`s have one symbol. Clang's name for a class in a
// specialization also has the types that the template declares, and these can have any
// expression. So Carbon doesn't take the name.

import Core library "io";
import Cpp inline '''c++
template <class T>
auto Make() {
  struct Local { T value; };
  return Local{};
}
using A = decltype(Make<int>());
using B = decltype(Make<char>());
''';

interface Name { fn Get() -> i32; }

impl Cpp.A as Name { fn Get() -> i32 { return 1; } }
impl Cpp.B as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.A.(Name.Get)());
  Core.Print(Cpp.B.(Name.Get)());
  return 0;
}
