// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: LINK-FAIL the C++ function that calls the pointer is only in the file of the generic function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   3

import Core library "io";
import library "library";
import Cpp inline '''c++
using IntFn = int (*)(int);
inline int Twice(int n) { return 2 * n; }
inline IntFn GetTwice() { return &Twice; }
''';

fn Run() -> i32 {
  let three: i32 = 3;
  Core.Print(Apply(Cpp.GetTwice(), 4, three));
  return 0;
}
