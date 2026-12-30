// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   6
//
// An `impl` that is declared before its definition is one `impl`, so C++ finds
// one operator, also after Carbon has used it.

import Core library "io";
import Cpp;
import library "lib";

fn Double(x: Length) -> i32 { return x + x; }

inline Cpp '''
inline int DoubleInCpp(const Carbon::Length& x) { return x + x; }
''';

fn Run() {
  Core.Print(Double({.n = 2}));
  Core.Print(Cpp.DoubleInCpp({.n = 3} as Length));
}
