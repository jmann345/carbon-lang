// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// CARBON-BUILD: library.carbon main.carbon
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   1
//   2
//   3
//   11
//   12
//   13
//   8
//   9
//   10
//   6
//   6
//
// Internal state of the C++ code of a library is initialized once, and is the
// same whether the library or C++ code of `main` uses it.

import Core library "io";
import library "library";
import Cpp inline '''c++
int MyLambda() { return Lambda(); }
int MyUnnamed() { return Unnamed(); }
int MyVariable() { return Variable(); }
int MyThread() { return Thread(); }
int MyCarbon() { return CallCarbon(); }
''';

fn Run() {
  Core.Print(GetLambda());
  Core.Print(Cpp.MyLambda());
  Core.Print(GetLambda());
  Core.Print(GetUnnamed());
  Core.Print(Cpp.MyUnnamed());
  Core.Print(GetUnnamed());
  Core.Print(GetVariable());
  Core.Print(Cpp.MyVariable());
  Core.Print(GetVariable());
  Core.Print(GetThread());
  Core.Print(Cpp.MyThread());
  Core.Print(GetThread());
  Core.Print(GetCarbon());
  Core.Print(Cpp.MyCarbon());
}
