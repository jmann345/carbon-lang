// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

private overload fn Pick[T: Core.Copy](unused x: T, n: i32) -> i32 {
  return n + 3;
}
private overload fn Pick[T: Core.Copy](unused x: T, unused b: bool) -> i32 {
  return 4;
}

fn CallB[T: Core.Copy](x: T) -> i32 {
  return 10 * Pick(x, 5) + Pick(x, true);
}
