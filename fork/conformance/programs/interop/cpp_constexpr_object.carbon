// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a `constexpr` C++ object of class type cannot be used as a value
// EXPECT-EXIT: 42
//
// A `constexpr` C++ object of class type initializes a Carbon variable. A C++
// variable can be read, and a `const` one can only be read
// (docs/design/interoperability/README.md, "Accessing global variables").

import Cpp inline '''c++
struct Point { int x; int y; };
inline constexpr Point kCorner{30, 12};
''';

fn Run() -> i32 {
  let corner: Cpp.Point = Cpp.kCorner;
  return corner.x + corner.y;
}
