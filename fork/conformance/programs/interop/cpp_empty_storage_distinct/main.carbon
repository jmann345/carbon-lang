// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   2
//
// The two globals in the library without C++ and the two locals are alive
// at once. Passing each address twice checks that aliases still agree.

import Core library "io";
import library "tags";
import Cpp;

inline Cpp '''c++
[[gnu::noinline]] inline int Count(const Carbon::Tag* a, const Carbon::Tag* b,
                                   const Carbon::Tag* c, const Carbon::Tag* d) {
  return 1 + (b != a) + (c != a && c != b) + (d != a && d != b && d != c);
}
''';

fn Run() {
  var a: Tag = {};
  var b: Tag = {};
  Core.Print(Cpp.Count(First(), Second(), &a, &b));
  Core.Print(Cpp.Count(First(), First(), &a, &a));
}
