// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH the empty aggregate skips the default initializer of its C++ member
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   1
//   10
//   2
//
// Initializing h must call Mk once to initialize the member f.
// Constructing r.h must do so again. Min checks each live object.

import Core library "io";
import Cpp inline '''c++
inline int made = 0;
struct Less { bool operator()(int a, int b) const { return a < b; } };
inline Less Mk() { ++made; return {}; }
struct H { [[no_unique_address]] Less f = Mk(); int Min(int a, int b) const { return (f(a, b)) ? a : b; } };
static_assert(__is_empty(H) && __is_aggregate(H));
inline int Made() { return made; }
''';
class Row { var h: Cpp.H; var n: i32; }
fn Run() {
  var h: Cpp.H = {};
  Core.Print(h.Min(8, 3));
  Core.Print(Cpp.Made());
  var r: Row = {.h = {}, .n = 6};
  Core.Print(r.h.Min(4, 5) + r.n);
  Core.Print(Cpp.Made());
}
