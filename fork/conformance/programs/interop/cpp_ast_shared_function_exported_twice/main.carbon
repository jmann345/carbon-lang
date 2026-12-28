// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: COMPILE-FAIL with one C++ AST, a Carbon function that the C++ code of two files calls has two C++ declarations: "definition with same mangled name"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   10
//
// The C++ code of the library and that of this file call one Carbon function. The
// C++ functions are `[[gnu::used]]`, so each object has both. It works without
// `--share-cpp-ast`.

import Core library "io";
import Cpp;
import library "lib";

inline Cpp '''c++
[[gnu::used]] inline int CallInMain(int n) { return n * Carbon::AddOne(1); }
''';

fn Run() {
  Core.Print(AddOneThroughCpp(3));
  Core.Print(Cpp.CallInMain(5));
}
