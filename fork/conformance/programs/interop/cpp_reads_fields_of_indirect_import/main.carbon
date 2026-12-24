// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   N6Carbon4Main5FirstE
//   N6Carbon4Main6SecondE
//
// This file imports `shapes` and not `parts`. C++ reads fields whose classes are in
// `parts`, and gives these classes the names that they have with an import.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <typeinfo>
''';
import library "shapes";

inline Cpp '''c++
int ReadFirst(const Carbon::HasFirst& a) { return a.first.n; }
int ReadSecond(const Carbon::HasSecond& b) { return b.second.n; }
void PrintNames() {
  std::puts(typeid(Carbon::HasFirst::first).name());
  std::puts(typeid(Carbon::HasSecond::second).name());
}
''';

fn Run() {
  Core.Print(Cpp.ReadFirst(MakeFirst(1)));
  Core.Print(Cpp.ReadSecond(MakeSecond(2)));
  Cpp.PrintNames();
}
