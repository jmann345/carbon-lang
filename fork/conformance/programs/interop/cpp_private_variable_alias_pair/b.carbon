// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

private var num: i32 = 20;
alias from_b = num;

fn ReadB() -> i32 { return num; }
