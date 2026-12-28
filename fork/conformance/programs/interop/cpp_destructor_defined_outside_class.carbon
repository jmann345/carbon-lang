// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when it destroys an object of a C++ class whose destructor is defined outside the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   -8
//
// The end of the scope of `v` runs the destructor of its class, wherever C++
// defines it.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
struct V {
  int z = 8;
  ~V();
};
V::~V() {
  std::printf("%d\\n", -z);
  std::fflush(stdout);
}
''';

fn Run() {
  var v: Cpp.V = Cpp.V.V();
  Core.Print(v.z);
}
