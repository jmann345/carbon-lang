// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "bridge";

import library "step";

fn Pick[T: type](unused tag: T, choose: bool, n: i32) -> i32 {
  return (if choose then Step else Step)(n);
}
