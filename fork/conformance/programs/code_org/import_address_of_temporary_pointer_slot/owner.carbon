// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

class Row {
  var n: i32;
  fn Address(ref self) -> i32* { return &self.n; }
}

var first: i32* = ({.n = 7} as Row).Address();
var second: i32* = ({.n = 7} as Row).Address();
alias Slot = &first;

fn Original() -> i32* { return first; }
