// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the temporary passed to Some is never destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   50
//   -4
//   -5
//   60
//
// The argument lives to the end of the scope of c. A local var is
// destroyed after the temporaries of its own initializer. The original
// (4) therefore dies before the copy inside the choice (5).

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

choice Opt(T: type) { Some(value: T), None }

fn Hold() {
  var unused c: Opt(Token) = Opt(Token).Some(Make(4));
  Core.Print(50);
}

fn Run() {
  Hold();
  Core.Print(60);
}
