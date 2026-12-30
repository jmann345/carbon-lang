// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   105
//   106
//   -6
//   50
//   -7
//   -5
//   -4
//
// Wrap copies 4 to 5. Keep copies the choice into a local and returns it.
// Its local dies before 50. The empty alternative also needs a valid
// generated copy body in the file instantiating the imported helper.

import Core library "io";
import library "lib";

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

fn Run() -> i32 {
  var s: Token = Make(4);
  var a: Opt(Token) = Wrap(s);
  var unused b: Opt(Token) = Keep(a);
  Core.Print(50);
  return 0;
}
