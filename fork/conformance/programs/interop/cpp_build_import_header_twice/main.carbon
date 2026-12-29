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
//   11
//   12
//
// Two files import one header with `import Cpp library`. As with a C++ header
// unit, the header is one translation unit: its `static` state exists once.

import Core library "io";
import library "library";
import Cpp library "fork/conformance/programs/interop/cpp_build_import_header_twice/counter.h";

fn Run() {
  Core.Print(CountInLibrary());
  Core.Print(Cpp.Count());
  Core.Print(CountInLibrary());
  Core.Print(HiddenInLibrary());
  Core.Print(Cpp.Hidden());
}
