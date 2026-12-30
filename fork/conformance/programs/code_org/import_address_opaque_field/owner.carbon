// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

class Hidden;

fn First() -> Hidden*;
fn Second() -> Hidden*;
fn Read(p: Hidden*) -> i32;

class Box {
  var tag: i32;
  var current: Hidden*;
}

var box: Box = {.tag = 31, .current = First()};
alias Slot = &box.current;
fn ReadCurrent() -> i32 { return Read(box.current); }
