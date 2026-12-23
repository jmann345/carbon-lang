// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

private var count: i32 = 20;
private var pair: (i32, i32) = (20, 21);

fn MakeLimitB() -> i32 { return 40; }
private var limit: const i32 = MakeLimitB();

fn CountB() -> i32 { return count; }

alias count_b = count;
alias limit_b = limit;
let ref second_b: i32 = pair.1;
