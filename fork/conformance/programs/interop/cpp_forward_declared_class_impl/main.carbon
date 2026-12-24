// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a lookup that needs the definition of a C++ class finds no `impl` in a file that only declares the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// A library defines a C++ class, and another file only declares it. Which `impl`
// a type has is the same in both files (docs/design/generics/terminology.md,
// "Coherence"). `--share-cpp-ast` gives that result.

import Core library "io";
import Cpp inline '''c++
struct Shape;
''';
import library "shape";

fn Run() -> i32 {
  Core.Print(AskInLibrary());
  Core.Print(Cpp.Shape.(Name.Get)());
  return 0;
}
