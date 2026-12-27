// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// A pointer and an optional pointer call the same C++ specialization. Each
// argument must refer to its own variable, even when two arguments alias.

import Core library "io";
import Cpp inline '''c++
template<typename T, typename U>
int Set(T&& p, U&& q, int& target) noexcept {
  p = &target;
  return &p == &q && q == &target;
}
''';

fn Run() {
  var a: i32 = 3;
  var b: i32 = 7;
  var nullable: Core.Optional(i32*) = &a;
  var pointer: i32* = &a;
  Core.Print(Cpp.Set(ref nullable, ref nullable, ref b));
  Core.Print(Cpp.Set(ref pointer, ref pointer, ref b));
  Core.Print(*pointer);
  Core.Print(Cpp.Set(ref pointer, ref nullable, ref a));
  Core.Print(*pointer);
  Core.Print(*nullable.Get());
}
