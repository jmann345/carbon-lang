// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when the classes in a method with a constraint of two C++ specializations each have an `impl` of one interface
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// The functions of the two `impl`s have one symbol. Clang's name for a class in a
// function with a constraint also has the constraint, which can be any expression. So
// Carbon doesn't take the name.

import Core library "io";
import Cpp inline '''c++
template <class T>
struct Box {
  auto Make() requires(sizeof(T) > 0) {
    struct Local { T value; };
    return Local{};
  }
};
using A = decltype(Box<int>().Make());
using B = decltype(Box<char>().Make());
''';

interface Name { fn Get() -> i32; }

impl Cpp.A as Name { fn Get() -> i32 { return 1; } }
impl Cpp.B as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.A.(Name.Get)());
  Core.Print(Cpp.B.(Name.Get)());
  return 0;
}
