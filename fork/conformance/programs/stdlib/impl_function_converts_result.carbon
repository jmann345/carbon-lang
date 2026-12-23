// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: interfaces powering language syntax (operators, conversions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   -4
//   25
//   60
//   7
//   8
//   -109
//   9
//   -9
//   10
//   11
//   12
//   13
//   1
//   2
//   3
//   15
//   116
//
// The function of an impl can have another return type than the interface
// declares, if it converts implicitly (docs/design/generics/details.md, "`impl`
// members vs `interface` members"). A call through the interface has the type
// that the interface declares, whoever makes it: the program, a copy, a
// conversion, an operator, a `for` loop or `?`. An object that the function
// returns and that is converted is destroyed once.

import Core library "io";

class Number { var n: i32; }
impl Number as Core.ImplicitAs(i64) {
  fn Convert(self) -> i32 { return self.n; }
}
fn PrintLong(n: i64) { Core.Print(n as i32); }

fn Implicit() {
  let one: Number = {.n = 1};
  var variable: i64 = one;
  PrintLong(variable);
  PrintLong({.n = 2} as Number);
  var element: (i32, i64) = (0, {.n = 3} as Number);
  PrintLong(element.1);
}

class Negative { var n: i32; }
impl Negative as Core.As(i64) {
  fn Convert(self) -> i32 { return -self.n; }
}

// The parameters are converted too.
interface Combine { fn Op(self, a: i32, b: i32) -> i64; }
impl Number as Combine {
  fn Op(self, a: i64, b: i64) -> i32 { return self.n + ((a * b) as i32); }
}

class Wrapped(T: type) { var n: i32; }
impl forall [T: type] Wrapped(T) as Core.ImplicitAs(i64) {
  fn Convert(self) -> i32 { return self.n; }
}
fn CallCombine[T: Combine](t: T) -> i64 { return t.(Combine.Op)(5, 10); }

class Copied {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> {.n: i32} { return {.n = self.n + 1}; }
  }
}

class Target {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
class Intermediate {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-100 - self.n); } }
  impl as Core.ImplicitAs(Target) {
    fn Convert(self) -> Target { return {.n = self.n}; }
  }
}
class Source { var n: i32; }
impl Source as Core.ImplicitAs(Target) {
  fn Convert(self) -> Intermediate { return {.n = self.n}; }
}
fn Destroyed() {
  let source: Source = {.n = 9};
  var target: Target = source;
  Core.Print(target.n);
}

impl Number as Core.AddWith(Number) where .Result = i64 {
  fn Op(self, other: Number) -> i32 { return self.n + other.n; }
}
impl Number as Core.Negate where .Result = i64 {
  fn Op(self) -> i32 { return -self.n; }
}
impl Number as Core.IndexWith(i32) where .ElementType = i64 {
  fn At(self, index: i32) -> i32 { return self.n + index; }
}
class Flag {
  var set: bool;
  impl as Core.ImplicitAs(bool) { fn Convert(self) -> bool { return self.set; } }
}

impl Number as Core.EqWith(Number) {
  fn Equal(self, other: Number) -> Flag { return {.set = self.n == other.n}; }
  fn NotEqual(self, other: Number) -> Flag {
    return {.set = not (self.n == other.n)};
  }
}
class Step {
  var value: i32;
  impl as Core.ImplicitAs(Core.Optional(i32)) {
    fn Convert(self) -> Core.Optional(i32) {
      if (self.value > 3) { return Core.Optional(i32).None(); }
      return Core.Optional(i32).Some(self.value);
    }
  }
}
class UpToThree {}
impl UpToThree as Core.Iterate where .ElementType = i32 and .CursorType = i32 {
  fn NewCursor(unused self) -> i32 { return 0; }
  fn Next(unused self, ref cursor: i32) -> Step {
    cursor += 1;
    return {.value = cursor};
  }
}

class Result { var ok: bool; var n: i32; }
class ResultBranch {
  var result: Result;
  impl as Core.ImplicitAs(Core.ControlFlow(i32, i32)) {
    fn Convert(self) -> Core.ControlFlow(i32, i32) {
      if (self.result.ok) {
        return Core.ControlFlow(i32, i32).Continue(self.result.n);
      }
      return Core.ControlFlow(i32, i32).Break(self.result.n);
    }
  }
}
class Failure {
  var n: i32;
  impl as Core.ImplicitAs(Result) {
    fn Convert(self) -> Result { return {.ok = false, .n = self.n + 100}; }
  }
}
impl Result as Core.Try where .ContinueType = i32 and .BreakType = i32 {
  fn Branch(self) -> ResultBranch {
    return {.result = {.ok = self.ok, .n = self.n}};
  }
  fn FromBreak(n: i32) -> Failure { return {.n = n}; }
}
fn AddOne(result: Result) -> Result {
  let n: i32 = result?;
  return {.ok = true, .n = n + 1};
}

fn Run() -> i32 {
  Implicit();
  PrintLong(({.n = 4} as Negative) as i64);

  let number: Number = {.n = 5};
  PrintLong(number.(Combine.Op)(4, 5));
  PrintLong(CallCombine({.n = 10} as Number));
  let wrapped: Wrapped(bool) = {.n = 7};
  PrintLong(wrapped);
  var copied: Copied = {.n = 7};
  var copy: Copied = copied;
  Core.Print(copy.n);
  Destroyed();

  PrintLong(number + number);
  PrintLong(-({.n = -11} as Number));
  let two: i32 = 2;
  PrintLong(({.n = 10} as Number)[two]);
  if (number == number) { Core.Print(13); }
  if (number != number) { Core.Print(14); }
  for (n: i32 in {} as UpToThree) { Core.Print(n); }
  Core.Print(AddOne({.ok = true, .n = 14}).n);
  Core.Print(AddOne({.ok = false, .n = 16}).n);
  return 0;
}
