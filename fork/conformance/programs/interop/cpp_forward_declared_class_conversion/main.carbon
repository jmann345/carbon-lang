// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a pointer to a C++ class does not convert to a pointer to its base class in a file that only declares the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// A library defines a C++ class with a base class, and another file only declares
// the two. A pointer to the class converts to a pointer to the base class
// (docs/design/expressions/implicit_conversions.md, "Pointer conversions"). If the
// file can't know that, it must not choose the other member of `Ask` without an
// error. `--share-cpp-ast` gives the expected result.

import Core library "io";
import Cpp inline '''c++
struct Base;
struct Shape;
''';
import library "shape";

fn Run() -> i32 {
  Core.Print(AskInLibrary());
  Core.Print(Ask(GetShape()));
  return 0;
}
