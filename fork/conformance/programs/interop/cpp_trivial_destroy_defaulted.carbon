// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL Carbon cannot prove trivial destruction for a C++20 record with a defaulted destructor
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7

import Core library "io";
import Cpp inline '''c++
struct Point { int n; ~Point() = default; };
inline Point Make() { return {7}; }
static_assert(__is_trivially_destructible(Point));
static_assert(__is_trivially_copyable(Point));
''';

fn Run() {
  Cpp.Point as Core.TrivialDestroy;
  var p: Cpp.Point = Cpp.Make();
  Core.Print(p.n);
}
