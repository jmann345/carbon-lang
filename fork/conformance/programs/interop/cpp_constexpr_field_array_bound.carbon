// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a field of a C++ `constexpr` object is rejected as a nonconstant array bound
// EXPECT-EXIT: 42

import Cpp inline '''c++
struct Shape { int x; int y; };
inline constexpr Shape shape{3, 2};
''';

fn Run() -> i32 {
  var pair: array(i32, Cpp.shape.y) = (17, 25);
  return pair[0] + pair[1];
}
