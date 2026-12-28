// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   6
//   7
//   8
//   9
//   10
//   11
//   12
//
// A template returns an object of a class that adapts a tuple or a struct: a new
// object that `Core.As` makes, and a copy of a parameter and of `*p`, which `as`
// gives the type that they have already. The template does what the same function
// without a template does (docs/design/README.md, "Checked and template
// parameters"): it copies the elements, so the class needs no `Core.Copy`.

import Core library "io";

class Number { var n: i32; }

class OneElement {
  adapt (i32,);
  fn Id(self) -> i32 { return (self as (i32,)).0; }
}
fn MakeOneElement(n: i32) -> OneElement {
  let t: (i32,) = (n,);
  return t as OneElement;
}
impl Number as Core.As(OneElement) {
  fn Convert(self) -> OneElement { return MakeOneElement(self.n); }
}

class OneField {
  adapt {.a: i32};
  fn Id(self) -> i32 { return (self as {.a: i32}).a; }
}
fn MakeOneField(n: i32) -> OneField {
  let s: {.a: i32} = {.a = n};
  return s as OneField;
}
impl Number as Core.As(OneField) {
  fn Convert(self) -> OneField { return MakeOneField(self.n); }
}

class Pair {
  adapt (i32, i32);
  fn Id(self) -> i32 { return (self as (i32, i32)).1; }
}
fn MakePair(n: i32) -> Pair {
  let t: (i32, i32) = (0, n);
  return t as Pair;
}
impl Number as Core.As(Pair) {
  fn Convert(self) -> Pair { return MakePair(self.n); }
}

class WithCopy {
  adapt (i32,);
  fn Id(self) -> i32 { return (self as (i32,)).0; }
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100);
      let t: (i32,) = (self.Id(),);
      return t as WithCopy;
    }
  }
}
fn MakeWithCopy(n: i32) -> WithCopy {
  let t: (i32,) = (n,);
  return t as WithCopy;
}
impl Number as Core.As(WithCopy) {
  fn Convert(self) -> WithCopy { return MakeWithCopy(self.n); }
}

fn ToOneElement[template T: type](x: T) -> OneElement { return x as OneElement; }
fn AtOneElement[template T: type](p: T*) -> OneElement { return *p as OneElement; }
fn ToOneField[template T: type](x: T) -> OneField { return x as OneField; }
fn AtOneField[template T: type](p: T*) -> OneField { return *p as OneField; }
fn ToPair[template T: type](x: T) -> Pair { return x as Pair; }
fn AtPair[template T: type](p: T*) -> Pair { return *p as Pair; }
fn ToWithCopy[template T: type](x: T) -> WithCopy { return x as WithCopy; }
fn AtWithCopy[template T: type](p: T*) -> WithCopy { return *p as WithCopy; }

fn Run() {
  let one: Number = {.n = 1};
  Core.Print(ToOneElement(one).Id());
  var two: OneElement = MakeOneElement(2);
  Core.Print(ToOneElement(two).Id());
  two = MakeOneElement(3);
  Core.Print(AtOneElement(&two).Id());
  let four: Number = {.n = 4};
  Core.Print(ToOneField(four).Id());
  var five: OneField = MakeOneField(5);
  Core.Print(ToOneField(five).Id());
  five = MakeOneField(6);
  Core.Print(AtOneField(&five).Id());
  let seven: Number = {.n = 7};
  Core.Print(ToPair(seven).Id());
  var eight: Pair = MakePair(8);
  Core.Print(ToPair(eight).Id());
  eight = MakePair(9);
  Core.Print(AtPair(&eight).Id());
  let ten: Number = {.n = 10};
  Core.Print(ToWithCopy(ten).Id());
  var eleven: WithCopy = MakeWithCopy(11);
  Core.Print(ToWithCopy(eleven).Id());
  eleven = MakeWithCopy(12);
  Core.Print(AtWithCopy(&eleven).Id());
}
