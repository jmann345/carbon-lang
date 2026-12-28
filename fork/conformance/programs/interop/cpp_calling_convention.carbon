// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL a direct call of a C++ function ignores its calling convention
// EXPECT-EXIT: 0
//
// A call of a C++ function uses the calling convention that its declaration
// gives. The function is `noexcept`, so Carbon calls it directly.

import Cpp inline '''c++
extern "C" __attribute__((ms_abi)) int Digits(int a, int b) noexcept {
  return a * 10 + b;
}
''';

fn Run() -> i32 {
  if (Cpp.Digits(1, 2) == 12) {
    return 0;
  }
  return 1;
}
