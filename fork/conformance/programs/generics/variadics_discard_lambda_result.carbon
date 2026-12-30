// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   -18
//   1
//   -11
//   2
//   -12
//   9
//   -19
//   8
//   -18
//   9
//   -19
//
// All three statements call the same lambda and discard the same kind
// of result. The expanded statement ends its Token at each iteration.
// The two ordinary statements still run when there are no elements.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Pack(... each n: i32) {
  alias make = fn (id: i32) -> Token {
    Core.Print(id);
    return (10 + id) as Token;
  };
  make(8);
  ... make(each n);
  make(9);
}

fn Run() {
  Pack(1, 2);
  Pack();
}
