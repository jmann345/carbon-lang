// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a C++ array that is declared without its size and defined later has the type of the first declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A header often declares an array without its size, and the definition gives it.
// The variable then has the type of the definition, `int[3]`. "Accessing global
// variables" in docs/design/interoperability/README.md: a C++ variable can be read
// through the `Cpp` package.

import Core library "io";
import Cpp inline '''c++
extern int table[];
int table[3] = {4, 5, 6};
''';

fn Run() -> i32 {
  Core.Print(Cpp.table[1]);
  return 0;
}
