// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the full alternative is discarded without copying or destroying its owner
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   50
//   -8
//   51
//   -7
//
// Replacing Full with Empty destroys the old Token once during assignment.
// The final empty slot does not own a token.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + (self as i32));
      return ((self as i32) + 1) as Self;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Make(n: i32) -> Token { return (n + 0) as Token; }

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }

fn Run() {
  var source: Token = Make(7);
  var slot: Slot(Token) = Slot(Token).Full(source);
  Core.Print(50);
  slot = Slot(Token).Empty;
  Core.Print(51);
}
