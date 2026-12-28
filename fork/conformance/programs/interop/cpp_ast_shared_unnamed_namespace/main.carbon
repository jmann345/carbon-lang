// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: COMPILE-FAIL with one C++ AST, the unnamed namespaces of two files are one: "redefinition of 'Local'"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   50
//
// A class in an unnamed namespace belongs to its file. It works without
// `--share-cpp-ast`.

import Core library "io";
import Cpp inline '''c++
namespace {
struct Local {
  int n;
};
}  // namespace

inline int ReadInMain(int n) {
  Local local = {n};
  return local.n * 10;
}
''';
import library "lib";

fn Run() {
  Core.Print(ReadThroughLib(3));
  Core.Print(Cpp.ReadInMain(5));
}
