// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -11
//   101
//   100
//   2
//   -12
//   102
//   1
//   -11
//   101
//   100
//   2
//   -12
//   102
//   3
//   -13
//   103
//   3
//   -13
//   103
//
// The expanded statements call the same lambda twice per argument.
// Each call on a positive input creates one Token. The lambda destroys
// the discarded result before the next print. Zero skips Produce.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Produce(n: i32) -> Token {
  Core.Print(n);
  return (10 + n) as Token;
}

fn Pack(... each n: i32) {
  alias visit = fn (id: i32) {
    if (id > 0) { Produce(id); }
    Core.Print(100 + id);
  };
  ... visit(each n);
  ... visit(each n);
}

fn Run() {
  Pack(1, 0, 2);
  Pack(3);
}
