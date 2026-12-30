// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   91
//   -1
//   2
//   -2
//   3
//   -3
//   4
//   -4
//   0
//
// A one-element tuple of Token is returned by copy. Its stored result
// dies at scope exit. Discarding it instead destroys it immediately,
// for either return spelling. A two-element tuple uses a return slot.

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

fn One(id: i32) -> auto { return (Make(id),); }
fn Explicit(id: i32) -> (Token,) { return (Make(id),); }
fn Two(id: i32) -> auto { return (Make(id), id); }

fn Store() {
  var unused result: (Token,) = One(1);
  Core.Print(91);
}

fn Run() {
  Store();
  One(2);
  Explicit(3);
  Two(4);
  Core.Print(0);
}
