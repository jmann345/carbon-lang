// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL the import of an operator of the class with a C++ type that this file does not declare is an error, although nothing uses the operator
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//
// The C++ code of this file doesn't declare `Num`, so it can't call the second
// `+`. It can still call the first one.

import Core library "io";
import library "shapes";
import Cpp;

inline Cpp '''c++
inline int Twice(const Carbon::X& x) { return x + x; }
''';

fn Run() {
  let x: X = {.v = 10};
  Core.Print(Cpp.Twice(x));
}
