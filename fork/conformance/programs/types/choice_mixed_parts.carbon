// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH an unconstrained scalar hides the copy and destruction of the checked part
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   105
//   106
//   -6
//   5
//   37
//   7
//   37
//   -7
//   -5
//   -4
//
// A single alternative contains one checked owner and an unconstrained scalar.
// The scalar cannot erase the checked Token copy or drop. Both values are read
// in both results.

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

choice Pair(T: Core.Copy & Core.Destroy, U: type) {
  Both(t: T, n: U),
  None
}

fn Wrap[T: Core.Copy & Core.Destroy, U: type](t: T, n: U) -> Pair(T, U) {
  return Pair(T, U).Both(t, n);
}

fn Keep[T: Core.Copy & Core.Destroy, U: type](o: Pair(T, U)) -> Pair(T, U) {
  var local: Pair(T, U) = o;
  return local;
}

fn Show(o: Pair(Token, i32)) {
  match (o) {
    case .Both(t: Token, n: i32) => {
      Core.Print(t as i32);
      Core.Print(n);
    }
    case .None => { Core.Print(0); }
  }
}

fn Run() -> i32 {
  var source: Token = Open(4);
  var first: Pair(Token, i32) = Wrap(source, 37 as i32);
  var second: Pair(Token, i32) = Keep(first);
  Show(first);
  Show(second);
  return 0;
}
