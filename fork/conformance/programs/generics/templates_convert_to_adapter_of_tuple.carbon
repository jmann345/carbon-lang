// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1001
//   -1
//   2
//   1002
//   -2
//   3
//   1003
//   4
//
// In a template, `n as Item` calls the `impl` of `Core.As` for the class of `n`.
// The type of the result is known in the definition of the template, but not
// whether it is a new object or a value. That is so for each class, also for one
// that adapts a tuple or a struct with one or more elements.

import Core library "io";

class Number {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

class Single {
  adapt (i32,);
  fn Id(self) -> i32 { return (self as (i32,)).0; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.Id()); } }
}
fn MakeSingle(n: i32) -> (i32,) { Core.Print(n); return (n,); }
impl Number as Core.As(Single) {
  fn Convert(self) -> Single { return MakeSingle(self.n) as Single; }
}

class Triple {
  adapt {.a: i32, .b: i64, .c: i64};
  fn Id(self) -> i32 { return (self as {.a: i32, .b: i64, .c: i64}).a; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.Id()); } }
}
fn MakeTriple(n: i32) -> {.a: i32, .b: i64, .c: i64} {
  Core.Print(n);
  return {.a = n, .b = 0, .c = 0};
}
impl Number as Core.As(Triple) {
  fn Convert(self) -> Triple { return MakeTriple(self.n) as Triple; }
}

class Pair {
  adapt (i32, i32);
  fn Id(self) -> i32 { return (self as (i32, i32)).0; }
}
fn MakePair(n: i32) -> (i32, i32) { return (n, 0); }
impl Number as Core.ImplicitAs(Pair) {
  fn Convert(self) -> Pair { return MakePair(self.n) as Pair; }
}

fn ToSingle[template T: Core.Copy](n: T) {
  var item: Single = n as Single;
  Core.Print(1000 + item.Id());
}
fn ToTriple[template T: Core.Copy](n: T) {
  var item: Triple = n as Triple;
  Core.Print(1000 + item.Id());
}
fn ToPair[template T: Core.Copy](n: T) {
  Core.Print(3);
  let item: Pair = n;
  Core.Print(1000 + item.Id());
}
fn IdOf(pair: Pair) -> i32 { return pair.Id(); }
fn PassPair[template T: Core.Copy](n: T) -> i32 { return IdOf(n as Pair); }

fn Run() -> i32 {
  let one: Number = {.n = 1};
  ToSingle(one);
  let two: Number = {.n = 2};
  ToTriple(two);
  let three: Number = {.n = 3};
  ToPair(three);
  let four: Number = {.n = 4};
  Core.Print(PassPair(four));
  return 0;
}
