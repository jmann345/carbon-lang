// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "data";

var n: i32 = 11;
fn Value() -> i32 { return n; }
alias P = &n;
