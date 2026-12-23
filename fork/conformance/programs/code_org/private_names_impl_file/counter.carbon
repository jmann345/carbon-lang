// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

private var count: i32 = 5;
alias visible_count = count;

private fn Bump();
alias VisibleBump = Bump;
fn Next() -> i32;

// This file calls a private function that the implementation file defines.
fn Skip() { Bump(); }
