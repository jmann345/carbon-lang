// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

fn Second({.x = first: i32, .y = second: i32}) -> i32 {
  return first * 10 + second;
}
