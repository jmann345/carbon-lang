// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private overload fn Pick[T: Core.Copy](unused x: T, n: i32) -> i32 {
  return n + 1;
}
private overload fn Pick[T: Core.Copy](unused x: T, unused b: bool) -> i32 {
  return 2;
}

fn CallA[T: Core.Copy](x: T) -> i32 {
  return 10 * Pick(x, 5) + Pick(x, true);
}
