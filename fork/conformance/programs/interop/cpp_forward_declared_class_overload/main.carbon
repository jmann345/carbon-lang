// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH an `overload fn` member that needs the definition of a C++ class is passed over in a file that only declares the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// A library defines a C++ class that has a default constructor, and another file
// only declares it. The constraint `Core.Default` holds in both files
// (docs/design/generics/terminology.md, "Coherence"). `--share-cpp-ast` gives that
// result.

import Core library "io";
import Cpp inline '''c++
struct Shape;
''';
import library "shape";

fn Run() -> i32 {
  Core.Print(AskInLibrary());
  Core.Print(Ask(GetShape()));
  return 0;
}
