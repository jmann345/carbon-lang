// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: COMPILE-FAIL with one C++ AST, the C++ class of a Carbon class that another file exported is not mapped back to the Carbon class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   5
//
// A C++ function of the library returns a Carbon class of the library.

import Core library "io";
import Cpp;
import library "lib";

fn Run() {
  let counter: Counter = Cpp.MakeInCpp(3);
  Core.Print(counter.n);
  Core.Print(Cpp.MakeInCpp(5).Get());
}
