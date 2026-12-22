// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL a field of a C++ global object is read and written at a wrong address, unless it is the first
// EXPECT-EXIT: 90
//
// Carbon reads the second field of a C++ global object, 20, and writes it. C++
// sees the write: 10 * 7. A C++ variable can be read, assigned and updated
// (docs/design/interoperability/README.md, "Accessing global variables").

import Cpp inline '''c++
struct Config { int width; int height; };
inline Config config = {10, 20};
inline int Area() { return config.width * config.height; }
''';

fn Run() -> i32 {
  let before: i32 = Cpp.config.height;
  Cpp.config.height = 7;
  return before + Cpp.Area();
}
