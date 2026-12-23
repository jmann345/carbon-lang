// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private var count: i32 = 10;
private var pair: (i32, i32) = (10, 11);

fn MakeLimitA() -> i32 { return 30; }
private var limit: const i32 = MakeLimitA();

fn CountA() -> i32 { return count; }

alias count_a = count;
alias limit_a = limit;
let ref second_a: i32 = pair.1;
