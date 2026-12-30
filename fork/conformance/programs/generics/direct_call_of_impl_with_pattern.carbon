// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   64
//   32
//   32
//   32
//   32
//   32
//   32
//   64
//
// A direct call of a generic function of an `impl` with another type for `b` than
// the interface has. The type parameter of the `impl` is deduced from the
// argument, also from a part of a tuple or struct pattern. In `Call`, the caller
// has a type parameter with the name, place and constraint of the one in `I`.

import Core library "io";

interface Show { fn Of(self) -> i32; }
impl i32 as Show { fn Of(unused self) -> i32 { return 32; } }
impl i64 as Show { fn Of(unused self) -> i32 { return 64; } }

interface I {
  fn Plain[T: Show & Core.Destroy](self, a: T, b: i32) -> i32;
  fn Tuple[T: Show & Core.Destroy](self, (a: T, b: i32)) -> i32;
  fn Struct[T: Show & Core.Destroy](self, {.a = a: T, .b = b: i32}) -> i32;
  fn Second[T: Core.Copy](self, (a: T, b: i32)) -> i32;
}

class C {}

impl C as I {
  fn Plain[U: Show & Core.Destroy](unused self, a: U, unused b: i64) -> i32 {
    return a.(Show.Of)();
  }
  fn Tuple[U: Show & Core.Destroy](unused self, (a: U, unused b: i64)) -> i32 {
    return a.(Show.Of)();
  }
  fn Struct[U: Show & Core.Destroy](
      unused self, {.a = a: U, .b = unused b: i64}) -> i32 {
    return a.(Show.Of)();
  }
  fn Second[U: Core.Copy](unused self, (unused a: U, b: i64)) -> i32 {
    return b as i32;
  }
}

fn Through[X: I, W: Show & Core.Destroy](x: X, w: W) {
  Core.Print(x.(I.Tuple)((w, 2)));
  Core.Print(x.(I.Struct)({.a = w, .b = 2}));
}

fn Call[T: Show & Core.Destroy, W: Show & Core.Destroy & Core.ImplicitAs(T)](
    c: C, t: T, w: W) {
  Core.Print(t.(Show.Of)());
  Core.Print(c.(I.Plain)(w, 2));
  Through(c, w);
  Core.Print(c.(I.Tuple)((w, 2)));
  Core.Print(c.(I.Struct)({.a = w, .b = 2}));
}

fn Run() {
  let c: C = {};
  Core.Print(c.(I.Second)((1 as i32, 2)));
  Core.Print(c.(I.Second)((true, 3)));
  Call(c, 1 as i64, 2 as i32);
  Core.Print(c.(I.Struct)({.a = 1 as i32, .b = 2}));
  Core.Print(c.(I.Tuple)((1 as i64, 2)));
}
