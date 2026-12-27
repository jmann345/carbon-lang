// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "state";

var tally: i32 = 5;
fn Increase(amount: i32) -> i32;
fn ReadTally() -> i32;
