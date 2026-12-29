// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the generic choice skips the adapter's copy and cleanup
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   31
//   107
//   108
//   7
//   8
//   9
//   -9
//   -8
//   -7
//
// Both specifics store an integer. Only the second copies and destroys a
// Token. Construction and copying the slot each need a new Token.

import Core library "io";

choice Slot(T: Core.Copy & Core.Destroy) { Empty, Full(item: T) }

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

fn Show(s: Slot(Token)) {
  match (s) {
    case .Empty => { Core.Print(0); }
    case .Full(t: Token) => { Core.Print(t as i32); }
  }
}

fn Run() {
  var n: Slot(i32) = Slot(i32).Full(31);
  var m: Slot(i32) = n;
  match (m) {
    case .Empty => { Core.Print(0); }
    case .Full(i: i32) => { Core.Print(i); }
  }

  var source: Token = Make(7);
  var a: Slot(Token) = Slot(Token).Full(source);
  var b: Slot(Token) = a;
  Core.Print(source as i32);
  Show(a);
  Show(b);
}
