// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH a new object converted to the type that it adapts is never destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   -3
//
// `Make` returns a new `Token`. Reading it as an `i32` doesn't end it, so it is
// destroyed at the end of the statement.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}
fn Make(id: i32) -> Token {
  Core.Print(id);
  return (id + 0) as Token;
}

fn Run() {
  Core.Print(Make(3) as i32);
}
