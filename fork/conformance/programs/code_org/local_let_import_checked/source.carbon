// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception


library "source";

fn Count(generic N: i32) -> i32 {
  let generic W: i32 = 4;
  return W + W + N;
}
