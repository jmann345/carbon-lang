// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the names of two C++ function pointer types are the same in a fingerprint, so the compiler crashes on the second function of the same name
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// An interface has an impl for each of two C++ function pointer types.

import Core library "io";
import Cpp inline '''c++
using IntFunction = int (*)(int);
using LongFunction = long long (*)(long long);
''';

interface HasValue { fn Value() -> i32; }
impl Cpp.IntFunction as HasValue {
  fn Value() -> i32 { return 1; }
}
impl Cpp.LongFunction as HasValue {
  fn Value() -> i32 { return 2; }
}

fn Run() {
  Core.Print(Cpp.IntFunction.(HasValue.Value)());
  Core.Print(Cpp.LongFunction.(HasValue.Value)());
}
