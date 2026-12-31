// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when it imports a constant that is a C++ pointer to a Carbon function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8

import Core library "io";
import library "callbacks";
import Cpp inline '''c++
#ifndef CALLBACKS_H_
#define CALLBACKS_H_
using Callback = int (*)(int);
inline int Call(Callback callback, int n) { return callback(n); }
#endif
''';

fn Run() { Core.Print(Cpp.Call(twice, 4)); }
