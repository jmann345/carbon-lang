// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

var count: i32 = 13;
var other: i32 = 13;
alias Original = &count;

class Holder(P: i32*) {
  var initial: i32;
  fn Change(self) -> i32 { return *P - self.initial; }
}

fn Snapshot() -> Holder(Original) {
  return {.initial = count};
}
