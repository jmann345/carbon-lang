// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   1
//   1
//
// Two files use a generic function with C++ function pointer types. The linker
// can only keep one of two functions if they have the same types.

import Core library "io";
import library "lib";
import library "other";
import Cpp inline '''c++
using Unary = int (*)(int);
using Binary = int (*)(int, int);
''';

fn Run() {
  Core.Print(PlainIsSame());
  Core.Print(IsSame(Cpp.Unary, Cpp.Binary));
  Core.Print(IsSame(Cpp.Binary, Cpp.Binary));
  Core.Print(IsSame(Cpp.Unary, Cpp.Unary));
}
