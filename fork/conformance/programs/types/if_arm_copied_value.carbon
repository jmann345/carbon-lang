// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   7
//   8
//   5
//   105
//   105
//   -5
//
// The value of an arm that is passed by copy, next to a temporary of the arm:
// one whose type depends on a parameter, and one of an object that outlives the
// arm.

import Core library "io";

fn Some[T: type](p: T*) -> Core.Optional(T*) {
  return Core.Optional(T*).Some(p);
}
fn HasEither[T: type](c: bool, p: T*) -> bool {
  let o: Core.Optional(T*) = if c then Some(p) else Some(p);
  return o.HasValue();
}

fn One[T: type](x: T*) -> (T*,) { return (x,); }
fn Pick[T: type](c: bool, x: T*, y: T*) -> T* {
  let t: (T*,) = if c then One(x) else One(y);
  return t.0;
}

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
class Key {
  var a: i32;
  var b: i32;
  var c: i32;
}
fn MakeKey(n: i32) -> Key { return {.a = n, .b = 0, .c = 0}; }
fn Find(unused k: Key, p: Token*) -> Token* { return p; }
fn Outside(c: bool, p: Token*) { Use(if c then *Find(MakeKey(3), p) else *p); }

fn Run() {
  var a: i32 = 7;
  var b: i32 = 8;
  if (HasEither(true, &a)) { Core.Print(1); }
  Core.Print(*Pick(true, &a, &b));
  Core.Print(*Pick(false, &a, &b));
  var t: Token = Make(5);
  Outside(true, &t);
  Outside(false, &t);
}
