// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

var count: i32 = 37;
alias Shared = count;
fn ReadInOwner() -> i32 { return count; }
