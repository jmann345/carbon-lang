// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the enclosing class makes a choice skip both copying and cleanup
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   108
//   50
//   -9
//   -8
//   -7
//
// The choice takes no parameters of its own. A specific for the enclosing
// class cannot turn the token into a raw integer.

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

class Box(T: type) {
  choice State { Full(value: Token), Empty }
}

fn Run() {
  var source: Token = Make(7);
  var a: Box(i32).State = Box(i32).State.Full(source);
  var unused b: Box(i32).State = a;
  Core.Print(50);
}
