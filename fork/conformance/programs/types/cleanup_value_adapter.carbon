// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   50
//   2
//   5
//   -2
//   50
//   3
//   5
//   -3
//   50
//   4
//   5
//   -4
//   50
//   5
//   5
//   -5
//   50
//   6
//   7
//   -7
//   -6
//   50
//   8
//   5
//   -8
//   50
//   1
//   -1
//   2
//   -2
//   3
//   -3
//   50
//   9
//   6
//   -9
//
// `Token` adapts `i32`, so it is passed by copy, but it has a destructor. Each
// temporary is destroyed once, at the end of its statement or, in a `let`, of
// the scope.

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
fn Start(id: i32) -> Source { return {.id = id}; }
impl Source as Core.ImplicitAs(Token) {
  fn Convert(self) -> Token { return Make(self.id); }
}

fn Use(unused x: Token) { Core.Print(5); }
fn UseTuple(x: (Token, i32)) { Core.Print(x.1); }
fn Peek(x: Token) -> i32 { return x as i32; }
fn Pair(unused x: Token, k: i32) { Core.Print(k); }
fn Find(n: i32) -> Core.Optional(i32) {
  if (n > 3) { return Core.Optional(i32).Some(n); }
  return Core.Optional(i32).None();
}
fn EarlyReturn(id: i32, n: i32) -> Core.Optional(i32) {
  Pair(Make(id), Find(n)?);
  return Core.Optional(i32).None();
}
fn Checked[T: Core.Destroy](unused x: T) { Core.Print(6); }

fn Run() {
  // A discarded result.
  Make(1);
  Core.Print(50);
  // An argument, a converted argument, and an element of a tuple.
  Use(Make(2));
  Core.Print(50);
  Use(Start(3));
  Core.Print(50);
  UseTuple((Make(4), 5));
  Core.Print(50);
  // The call happens, or the statement returns before it.
  EarlyReturn(5, 5);
  Core.Print(50);
  if (Peek(Make(6)) > 0 and Peek(Make(7)) > 0) { Core.Print(50); }
  EarlyReturn(8, 5);
  Core.Print(50);
  // Each evaluation of a condition.
  var i: i32 = 1;
  while (Peek(Make(i)) < 3) { ++i; }
  Core.Print(50);
  let unused last: Token = Make(9);
  Checked(1 as i32);
}
