// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// Each library has its own private Worker. Its callback must use the Step
// defined on that class, even though neither Step has a native definition.

import Core library "io";
import library "a";
import library "b";
import Cpp;

inline Cpp '''c++
extern "C" int Apply(int (*op)(int, int)) noexcept { return op(7, 4); }
''';

fn Run() {
  Core.Print(InvokeA(true));
  Core.Print(InvokeB(true));
}
