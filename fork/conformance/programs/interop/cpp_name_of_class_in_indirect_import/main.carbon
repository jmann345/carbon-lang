// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   N6Carbon4Main5FirstE
//   N6Carbon4Main6SecondE
//
// This file imports `shapes` and not `parts`. The classes of the fields have the
// names in C++ that they have in a file with an import of `parts`.

import Cpp inline '''c++
#include <cstdio>
#include <typeinfo>
''';
import library "shapes";

inline Cpp '''c++
void PrintNames() {
  std::puts(typeid(Carbon::HasFirst::first).name());
  std::puts(typeid(Carbon::HasSecond::second).name());
}
''';

fn Run() { Cpp.PrintNames(); }
