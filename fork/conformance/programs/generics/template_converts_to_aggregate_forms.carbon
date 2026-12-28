// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   72
//   107
//   1
//   7
//   9
//   104
//   89
//   72
//   71
//   34
//   56
//
// A template converts its parameter's object to a struct or tuple type with
// `as`, then uses the result as a value, binds it to a `var`, reorders the
// struct's fields, reads a field of it directly, or initializes an array or a
// class from it. The conversion calls a class's `Core.As` implementation, or is
// an identity when the argument already has the struct or tuple type
// (docs/design/templates.md).

import Core library "io";

class Pair { var a: i32; var b: i32; }
class Number { var n: i32; }
impl Number as Core.As({.a: i32, .b: i32}) {
  fn Convert(self) -> {.a: i32, .b: i32} { return {.a = self.n, .b = 1}; }
}
impl Number as Core.As((i32, i32)) {
  fn Convert(self) -> (i32, i32) { return (self.n, 2); }
}

fn SumFields[template T: type](x: T) -> i32 {
  let both: {.a: i32, .b: i32} = x as {.a: i32, .b: i32};
  return both.a + both.b;
}

fn TupleDigits[template T: type](x: T) -> i32 {
  let t: (i32, i32) = x as (i32, i32);
  return t.0 * 10 + t.1;
}

fn AddToVar[template T: type](x: T) -> i32 {
  var both: {.a: i32, .b: i32} = x as {.a: i32, .b: i32};
  both.a += 100;
  return both.a;
}

fn Reordered[template T: type](x: T) -> i32 {
  let s: {.b: i32, .a: i32} = x as {.a: i32, .b: i32};
  return s.b;
}

fn FieldOfResult[template T: type](x: T) -> i32 {
  return (x as {.a: i32, .b: i32}).a;
}

fn ToArray[template T: type](x: T) -> i32 {
  var arr: array(i32, 2) = x as (i32, i32);
  return arr[0] * 10 + arr[1];
}

fn ToClass[template T: type](x: T) -> i32 {
  var pair: Pair = x as {.a: i32, .b: i32};
  return pair.a * 10 + pair.b;
}

fn Run() -> i32 {
  let number: Number = {.n = 7};
  Core.Print(SumFields(number));
  Core.Print(TupleDigits(number));
  Core.Print(AddToVar(number));
  Core.Print(Reordered(number));
  Core.Print(FieldOfResult(number));
  let s: {.a: i32, .b: i32} = {.a = 4, .b = 5};
  Core.Print(SumFields(s));
  Core.Print(AddToVar(s));
  let p: (i32, i32) = (8, 9);
  Core.Print(TupleDigits(p));
  Core.Print(ToArray(number));
  Core.Print(ToClass(number));
  let q: (i32, i32) = (3, 4);
  Core.Print(ToArray(q));
  let r: {.a: i32, .b: i32} = {.a = 5, .b = 6};
  Core.Print(ToClass(r));
  return 0;
}
