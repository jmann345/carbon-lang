// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   110
//
// Instantiating both generics here must preserve the identity of each
// library's private function, even though the C++ signatures match.

import Core library "io";
import library "a";
import library "b";
import Cpp inline '''c++
using Op = int (*)(int);
extern "C" int Apply(Op op) noexcept { return op(10); }
''';

fn Run() {
  Core.Print(InvokeA(true));
  Core.Print(InvokeB(true));
}
