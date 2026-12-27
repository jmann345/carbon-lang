// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a class of a library that is only imported through another one can have another scope here than there, and C++ rejects the second such class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// This file imports `shapes` and not `parts`. C++ reads fields whose classes are in
// `parts`.

import Core library "io";
import Cpp;
import library "shapes";

inline Cpp '''c++
int ReadFirst(const Carbon::HasFirst& a) { return a.first.n; }
int ReadSecond(const Carbon::HasSecond& b) { return b.second.n; }
''';

fn Run() {
  Core.Print(Cpp.ReadFirst(MakeFirst(1)));
  Core.Print(Cpp.ReadSecond(MakeSecond(2)));
}
