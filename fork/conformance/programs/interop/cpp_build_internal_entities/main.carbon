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
//   1
//   1
//   1
//   1
//   1
//   2
//   2
//   1
//   1
//   5
//   5
//   5
//   5
//   5
//   5
//   5
//   10
//   10
//   5
//   5
//   2
//   2
//   1
//   2
//   2
//   1
//   1
//   3
//   3
//   2
//   2
//
// Two files of a build have C++ entities with internal linkage of the same names
// and of many kinds. Each file keeps its own, whatever the kind and however early
// Clang needs its name.

import library "a";
import library "b";

fn Run() {
  PrintA();
  PrintB();
  PrintA();
}
