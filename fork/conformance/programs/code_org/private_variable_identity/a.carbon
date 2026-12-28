// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private var count: i32 = 7;
alias count_a = count;
let ref view_a: const i32 = count;
fn ReadA() -> i32 { return count; }
