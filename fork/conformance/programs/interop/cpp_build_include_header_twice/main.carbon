// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// CARBON-BUILD: library.carbon main.carbon
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: OUTPUT-MISMATCH a file sees the macros and the internal names of the files that it imports, so its include adds nothing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//   11
//   11
//
// Two files include one header in inline C++, which copies its text. As in C++,
// each file has its own `static` state.

import Core library "io";
import library "library";
import Cpp inline '''c++
#include "fork/conformance/programs/interop/cpp_build_include_header_twice/counter.h"
''';

fn Run() {
  Core.Print(CountInLibrary());
  Core.Print(Cpp.Count());
  Core.Print(CountInLibrary());
  Core.Print(HiddenInLibrary());
  Core.Print(Cpp.Hidden());
}
