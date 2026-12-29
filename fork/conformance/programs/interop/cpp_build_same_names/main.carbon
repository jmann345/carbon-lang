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
//   1000
//   2
//   2
//   2000
//   10
//   20
//   100
//   200
//
// Two files of a build have `static` functions and variables, unnamed namespaces
// and macros of the same names. Each file keeps its own.

import Core library "io";
import library "a";
import library "b";
import Cpp inline '''c++
int CallValueA() { return ValueA(); }
int CallValueB() { return ValueB(); }
int CallStateA() { return StateA(); }
int CallStateB() { return StateB(); }
''';

fn Run() {
  PrintA();
  PrintB();
  Core.Print(Cpp.CallValueA());
  Core.Print(Cpp.CallValueB());
  Core.Print(Cpp.CallStateA());
  Core.Print(Cpp.CallStateB());
}
