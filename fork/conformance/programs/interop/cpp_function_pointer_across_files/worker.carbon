// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "worker";

import Cpp inline '''c++
using Op = int (*)(int);
extern "C" int Apply(Op op) noexcept;
''';

fn Increment(n: i32) -> i32 { return n + 1; }

fn Invoke[T: type](unused x: T, choose: bool) -> i32 {
  // Both branches have the same function type. Their result is a runtime
  // value, so this conversion is lowered in the body of each specific.
  let callback: Cpp.Op = if choose then Increment else Increment;
  return Cpp.Apply(callback);
}
