// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an arm of an `if` expression doesn't destroy a new object that is passed by copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   101
//   -1
//   50
//   2
//   102
//   -2
//   50
//   7
//   -1
//
// The object lives until the end of the statement, and only the arm that ran
// made one. The value of a `Handle` is a pointer that the destructor uses.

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
fn Use(x: Token) { Core.Print(100 + (x as i32)); }

class Handle {
  adapt i32*;
  impl as Core.DestroyImpl {
    fn Op(ref self) { *(self as i32*) = -1; }
  }
}
fn Same(p: i32*) -> i32* { return p; }
fn Open(p: i32*) -> Handle { return Same(p) as Handle; }
fn Read(h: Handle) -> i32 { return *(h as i32*); }

fn Pick(c: bool) {
  Use(if c then Make(1) else Make(2));
  Core.Print(50);
}

fn Run() {
  Pick(true);
  Pick(false);
  var a: i32 = 7;
  var b: i32 = 8;
  Core.Print(Read(if b == 8 then Open(&a) else Open(&b)));
  Core.Print(a);
}
