// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

class Hidden;

fn First() -> Hidden*;
fn Second() -> Hidden*;
fn Read(p: Hidden*) -> i32;

var current: Hidden* = First();
alias Slot = &current;
fn ReadCurrent() -> i32 { return Read(current); }
