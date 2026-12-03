// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//
// A C++20 concept imports into Carbon as a named compile-time predicate.
// `Cpp.IsLarge(T)` is evaluated at compile time to a `bool` and used as an
// argument to a Carbon generic class, then observed at runtime: Small (1 byte)
// fails the predicate -> 0, Large (8 bytes) satisfies it -> 1.

import Core library "io";
import Cpp inline '''
struct Small {};
struct Large { int a; int b; };
template<typename T> concept IsLarge = sizeof(T) > 4;
''';

class Tag(B: bool) {
  fn Value() -> i32 { if (B) { return 1; } return 0; }
}

fn Run() -> i32 {
  Core.Print(Tag(Cpp.IsLarge(Cpp.Small)).Value());
  Core.Print(Tag(Cpp.IsLarge(Cpp.Large)).Value());
  return 0;
}
