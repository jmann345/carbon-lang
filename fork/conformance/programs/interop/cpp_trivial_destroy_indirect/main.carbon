// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the trivial destructor of an imported C++20 field is hidden from its Carbon holder
// COMPILE-ARGS: --share-cpp-ast --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7

import Core library "io";
import Cpp inline '''c++
#ifndef CARBON_TEST_POINT_DEFINED
#define CARBON_TEST_POINT_DEFINED
struct Point { int n; ~Point() = default; };
#endif
''';
import library "boxes";

fn Run() {
  Item as Core.TrivialDestroy;
  Holder as Core.TrivialDestroy;
  var h: Holder = {.p = Get()};
  Core.Print(h.p.n);
}
