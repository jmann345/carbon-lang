// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL importing the alias of a C++ function through another file is unsupported
// EXPECT-EXIT: 8

import library "reading";
import Cpp;

inline Cpp '''c++
int Use() { return Carbon::Read(); }
''';

fn Run() -> i32 {
  return Cpp.Use();
}
