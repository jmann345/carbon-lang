// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -1
//   3
//   1
//   -1
//   4
//   -2
//   5
//
// A one-element tuple of () has a by-copy representation and occupies
// zero bytes. Token lives through Use and dies at the end of its statement.
// Empty has no value representation, but discarding it still ends a lifetime.
// Neither an explicit nor an implicit unit result owns a Token or an Empty.

import Core library "io";

class Token {
  adapt ((),);
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(-1); }
  }
}

class Empty {
  adapt {};
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(-2); }
  }
}

fn One() -> ((),) { return ((),); }
fn Make() -> Token {
  Core.Print(1);
  return One() as Token;
}
fn Use(unused token: Token) { Core.Print(2); }
fn Unit() -> () { Core.Print(3); return (); }
fn MakeEmpty() -> Empty {
  Core.Print(4);
  return {} as Empty;
}
fn NoResult() { Core.Print(5); }

fn Run() -> i32 {
  Use(Make());
  Unit();
  Make();
  MakeEmpty();
  NoResult();
  return 0;
}
