// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   8
//   -100
//   -100
//   76
//   -3
//   -2
//   1
//   7
//   5
//   -100
//   -100
//   5
//   6
//   -100
//   6
//   -100
//   7
//   7
//   -100
//   7
//   7
//   -1
//   8
//   -100
//   8
//   -100
//   7
//   8
//   -100
//
// In a template, `?` on an operand that depends on a parameter gives the value
// on success and returns early on failure, wherever an expression can hold it:
// the function does what it does with the types written in
// (docs/design/templates.md, "Overview"). Each function runs on both paths, and
// `Statements` and `OfParameterType` with two argument types. A failure prints
// a negative number.

import Core library "io";

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}
fn Check(id: i32) -> Core.Result(i32, i32) {
  if (id > 3) { return Core.Result(i32, i32).Success(id); }
  return Core.Result(i32, i32).Failure(-id);
}
fn PrintOptional(x: Core.Optional(i32)) {
  if (x.HasValue()) { Core.Print(x.Get()); } else { Core.Print(-100); }
}
fn PrintResult(x: Core.Result(i32, i32)) {
  match (x) {
    case .Success(value: i32) => { Core.Print(value); }
    case .Failure(error: i32) => { Core.Print(error); }
  }
}

fn Statements[template T: type](x: T) -> Core.Optional(i32) {
  Find(x)?;
  let y: i32 = Find(x)? + 1;
  var z: i32 = 0;
  z = Find(y)?;
  return Core.Optional(i32).Some(z);
}

fn Add(a: i32, b: i32) -> i32 { return a * 10 + b; }
fn Arguments[template T: type](x: T) -> Core.Result(i32, i32) {
  return Check(Add(Check(x)?, Check(Check(x)? - 1)?));
}

fn ControlFlow[template T: type](x: T) -> Core.Optional(i32) {
  if (Find(x)? > 5 and Find(x - 3)? == 4) { Core.Print(1); }
  var count: i32 = 0;
  while (count < Find(x)?) { count += 2; }
  for (i: i32 in Core.Range(Find(x)? - 4)) { Core.Print(Find(x - 2 * i)?); }
  return Core.Optional(i32).Some(count);
}

fn Arms[template T: type](x: T, first: bool) -> Core.Optional(i32) {
  let y: i32 = if first then Find(x)? else Find(x - 3)?;
  return Core.Optional(i32).Some(y);
}

fn OfParameterType[template T: type](x: T) -> T {
  Core.Print(x?);
  return x;
}
fn OfDependentType[template T: type](x: Core.Optional(T)) -> Core.Optional(T) {
  let y: T = x?;
  return Core.Optional(T).Some(y + 1);
}

class Finder(template T: type) {
  var id: T;
  fn Next(self) -> Core.Optional(i32) {
    return Core.Optional(i32).Some(Find(self.id)? + 1);
  }
}
fn FindConstant(template N: i32) -> Core.Optional(i32) {
  Core.Print(Find(N)?);
  return Find(N + 1);
}

fn Run() -> i32 {
  PrintOptional(Statements(7 as i32));
  PrintOptional(Statements(7 as i16));
  PrintOptional(Statements(1 as i32));
  PrintOptional(Statements(1 as i16));
  PrintResult(Arguments(7 as i32));
  PrintResult(Arguments(4 as i32));
  PrintResult(Arguments(2 as i32));
  PrintOptional(ControlFlow(7 as i32));
  PrintOptional(ControlFlow(6 as i32));
  PrintOptional(ControlFlow(5 as i32));
  PrintOptional(ControlFlow(1 as i32));
  PrintOptional(Arms(6 as i32, true));
  PrintOptional(Arms(6 as i32, false));
  PrintOptional(OfParameterType(Find(7)));
  PrintOptional(OfParameterType(Find(1)));
  PrintResult(OfParameterType(Check(7)));
  PrintResult(OfParameterType(Check(1)));
  PrintOptional(OfDependentType(Find(7)));
  PrintOptional(OfDependentType(Find(1)));
  PrintOptional(({.id = 7} as Finder(i32)).Next());
  PrintOptional(({.id = 1} as Finder(i32)).Next());
  PrintOptional(FindConstant(7));
  PrintOptional(FindConstant(3));
  return 0;
}
