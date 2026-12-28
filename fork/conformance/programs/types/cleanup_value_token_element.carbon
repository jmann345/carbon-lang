// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: DIFF-MISMATCH extracting a by-copy adapter as a tuple or struct value element omits its destructor
// EXPECT-EXIT: 0
//
// A fresh Token needs destruction after the call, whether made directly
// in a tuple or by conversion of a struct field.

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

class Source { var id: i32; }
fn Start() -> Source { return {.id = 2}; }
impl Source as Core.ImplicitAs(Token) {
  fn Convert(self) -> Token { return Make(self.id); }
}

fn TupleArg(x: (Token, i32)) { Core.Print(x.1); }
fn StructArg(x: {.item: Token, .k: i32}) { Core.Print(x.k); }

fn Run() -> i32 {
  TupleArg((Make(1), 5));
  StructArg({.item = Start(), .k = 6});
  return 0;
}
