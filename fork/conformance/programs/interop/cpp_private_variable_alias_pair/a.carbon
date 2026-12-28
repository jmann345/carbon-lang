// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private var num: i32 = 10;
alias from_a = num;

fn ReadA() -> i32 { return num; }
