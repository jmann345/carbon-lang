// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// CARBON-BUILD: a.carbon b.carbon main.carbon
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//   11
//   11
//
// Two libraries include one header in inline C++, which copies its text. As in C++,
// each file has its own `static` state.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CountInA());
  Core.Print(CountInB());
  Core.Print(CountInA());
  Core.Print(HiddenInA());
  Core.Print(HiddenInB());
}
