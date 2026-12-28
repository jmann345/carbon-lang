// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: COMPILE-FAIL with one C++ AST, a class in the unnamed namespace of one file hides that of another file: "unknown type name 'Local'"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   50
//
// Two libraries that don't import each other each have a class of one name in an
// unnamed namespace, which belongs to its translation unit. It works without
// `--share-cpp-ast`.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(FromA(3));
  Core.Print(FromB(5));
}
