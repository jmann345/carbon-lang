// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a fixed field of a generic choice cannot yet store the inner choice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   104
//   105
//   50
//   -6
//   -5
//   -4
//   -3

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

choice In(T: type) { Has(v: T), No }
choice Out(T: type) { Some(value: In(Token)), None }

fn Run() {
  var s: Token = Make(3);
  var i: In(Token) = In(Token).Has(s);
  var a: Out(Token) = Out(Token).Some(i);
  var unused b: Out(Token) = a;
  Core.Print(50);
}
