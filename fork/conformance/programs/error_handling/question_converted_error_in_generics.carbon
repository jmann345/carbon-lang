// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1002
//   1001
//   3
//   2
//   2009
//   1002
//   1001
//   -5
//   3
//   3009
//   1002
//   1001
//   -5
//   4
//   1003
//   1002
//   1001
//   9
//   5
//   2009
//   1003
//   1002
//   1001
//   -5
//   6
//   3009
//   1002
//   1001
//   -5
//   7
//   3002
//   2001
//
// When `?` returns early in a checked generic or a template, the error that it
// passes on can convert to a type that is a parameter. The converted error (2000
// and 3000) is destroyed once and first, then the temporaries of the expression,
// then the variables. No error is destroyed when `?` gives the value.

import Core library "io";

class Alpha {
  var code: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(2000 + self.code); }
  }
}

class Beta {
  var padding: i64;
  var code: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(3000 + self.code); }
  }
}

impl i32 as Core.ImplicitAs(Alpha) {
  fn Convert(self) -> Alpha { return {.code = self}; }
}
impl i32 as Core.ImplicitAs(Beta) {
  fn Convert(self) -> Beta { return {.padding = 1, .code = self}; }
}

class Wrap(E: type) { var value: i32; }
final impl forall [E: type] Wrap(E) as Core.Try
    where .ContinueType = i32 and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(i32, E);
  fn FromBreak(unused e: E) -> Self { return {.value = -5}; }
}

class Object {
  var id: i32;
  fn Get(self) -> i32 { return self.id; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}

fn Make(id: i32) -> Object { return {.id = id}; }

fn Check(id: i32) -> Core.Result(i32, i32) {
  if (id < 8) { return Core.Result(i32, i32).Success(id); }
  return Core.Result(i32, i32).Failure(id);
}

fn Generic[Dest: Core.Destroy, Source: Core.ImplicitAs(Dest)](
    unused dest: Dest*, a: Core.Result(i32, Source),
    b: Core.Result(i32, Source)) -> Wrap(Dest) {
  var unused object: Object = Make(1);
  return {.value = Make(2).Get() + a? + (if a? > 3 then b? else 0)};
}

fn Template(template E: type, id: i32) -> Wrap(E) {
  var unused object: Object = Make(1);
  return {.value = Make(2).Get() + Check(Check(id)? + Make(3).Get())?};
}

fn Run() -> i32 {
  var alpha: Alpha = {.code = 1};
  var beta: Beta = {.padding = 1, .code = 2};
  Core.Print(1);
  Core.Print(Generic(&alpha, Check(1), Check(9)).value);
  Core.Print(2);
  Core.Print(Generic(&alpha, Check(9), Check(9)).value);
  Core.Print(3);
  Core.Print(Generic(&beta, Check(5), Check(9)).value);
  Core.Print(4);
  Core.Print(Template(Alpha, 4).value);
  Core.Print(5);
  Core.Print(Template(Alpha, 6).value);
  Core.Print(6);
  Core.Print(Template(Beta, 9).value);
  Core.Print(7);
  return 0;
}
