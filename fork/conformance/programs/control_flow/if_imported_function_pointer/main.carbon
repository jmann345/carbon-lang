// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 42

import library "step";
import Cpp inline '''c++
using Op = int (*)(int);
inline int Apply(Op op, int n) { return op(n); }
''';

fn Pick(choose: bool, n: i32) -> i32 {
  let callback: Cpp.Op = if choose then Step else Step;
  return Cpp.Apply(callback, n);
}

fn Run() -> i32 { return Pick(true, 19) + Pick(false, 21); }
