// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL reserving unformed storage instantiates the deleter of an incomplete pointee
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// Handle is complete, but its pointee is not. There is storage for a
// Handle and no live Handle whose default deleter could need Impl.

import Core library "io";
import Cpp inline '''c++
#include <memory>
struct Impl;
using Handle = std::unique_ptr<Impl>;
''';

fn Reserve() { var unused raw: Core.MaybeUnformed(Cpp.Handle); }

fn Run() {
  Reserve();
  Core.Print(1);
}
