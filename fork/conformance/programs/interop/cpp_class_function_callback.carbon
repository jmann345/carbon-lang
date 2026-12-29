// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL a function of a class that has no `self` does not convert to a C++ function pointer
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Apply(int (*function)(int), int n) { return function(n); }
''';

class Numbers {
  fn Double(n: i32) -> i32 { return n * 2; }
}

fn Run() { Core.Print(Cpp.Apply(Numbers.Double, 4)); }
