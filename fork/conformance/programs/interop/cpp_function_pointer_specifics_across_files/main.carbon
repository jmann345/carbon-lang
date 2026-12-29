// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   -1
//
// `Invoke` has two specifics, in two files. The linker must not take one for
// the other, which would call `Add` with one argument.

import Core library "io";
import library "library";
import Cpp inline '''c++
using PairFn = int (*)(int, int);
inline int Add(int a, int b) { return a + b; }
inline PairFn GetAdd() { return &Add; }
''';

fn Run() -> i32 {
  Core.Print(InvokeInLibrary());
  Core.Print(Invoke(Cpp.GetAdd(), 5));
  return 0;
}
