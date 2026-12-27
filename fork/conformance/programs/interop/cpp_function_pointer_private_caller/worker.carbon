// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "worker";

import Cpp inline '''c++
using Op = int (*)(int);
extern "C" int Apply(Op op) noexcept;
''';

private fn Step(n: i32) -> i32 { return n + 1; }

fn Invoke[T: type](unused x: T, choose: bool) -> i32 {
  let callback: Cpp.Op = if choose then Step else Step;
  return Cpp.Apply(callback);
}
