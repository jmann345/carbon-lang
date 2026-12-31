// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: COMPILE-FAIL the thunk for a call uses the first declaration of the function, which does not have the default argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// A call of a C++ function can leave out an argument that has a default, also if
// a later declaration of the function has added it.

import Core library "io";
import Cpp inline '''c++
int Next(int a, int b);
int Next(int a, int b = 3);
inline int Next(int a, int b) { return a + b; }
''';

fn Run() { Core.Print(Cpp.Next(1)); }
