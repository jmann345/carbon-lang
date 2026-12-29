// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH a generic choice stores an adapter's bytes and skips its operations
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   104
//   105
//   106
//   -6
//   4
//   5
//   7
//   -7
//   -5
//   -4
//
// The source is borrowed by Wrap. Three copies produce 5 in Some, 6 in Keep's
// local and 7 in the return slot. The local dies before the caller observes the
// result. Empty requires no Token.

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

fn Open(n: i32) -> Token { return (n + 0) as Token; }

choice Opt(T: type) { Some(value: T), None }

fn Wrap[T: type](x: T) -> Opt(T) {
  return Opt(T).Some(x);
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

fn Show(o: Opt(Token)) {
  match (o) {
    case .Some(t: Token) => { Core.Print(t as i32); }
    case .None => { Core.Print(0); }
  }
}

fn Run() -> i32 {
  Show(Keep(Opt(Token).None));
  var source: Token = Open(4);
  var first: Opt(Token) = Wrap(source);
  var second: Opt(Token) = Keep(first);
  Core.Print(source as i32);
  Show(first);
  Show(second);
  return 0;
}
