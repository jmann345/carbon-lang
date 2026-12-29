// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// CARBON-BUILD: main.carbon library.carbon library.impl.carbon
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: OUTPUT-MISMATCH in one module, all C++ variables are initialized before the first Carbon variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   9
//   10
//
// The variables of a file are initialized after those of the files that it
// imports, and its C++ variables before its Carbon variables. Here each one reads
// the one before it, and `main` is first on the command line.

import Core library "io";
import library "library";
import Cpp;

fn GetForCpp() -> i32 { return GetLibrary(); }

inline Cpp '''c++
static int cpp_main = Carbon::GetForCpp() + 1;
inline int cpp_inline = Carbon::GetForCpp() + 1;
inline int GetStatic() { return cpp_main; }
''';

var carbon_main: i32 = Cpp.cpp_inline + 1;

fn Run() {
  Core.Print(GetLibrary() - 1);
  Core.Print(GetLibrary());
  Core.Print(Cpp.GetStatic());
  Core.Print(carbon_main);
}
