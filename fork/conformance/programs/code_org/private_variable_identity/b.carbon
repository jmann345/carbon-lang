// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

private var count: i32 = 19;
alias count_b = count;
let ref view_b: const i32 = count;
fn ReadB() -> i32 { return count; }
