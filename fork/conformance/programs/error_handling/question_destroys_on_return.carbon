// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1005
//   1001
//   1001
//   30
//   37
//   2008
//   38
//
// The early return of `?` destroys what a `return` in its place would destroy
// (docs/design/error_handling.md, "Semantics and desugaring"): not the variable
// that is being initialized, and the error that was converted for the return
// type only if there is one.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
fn Make(id: i32) -> Object { return {.id = id}; }

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn InitializeVar(id: i32) -> Core.Optional(i32) {
  var unused a: Object = Make(1);
  var unused b: Object = Make(Find(id)?);
  return Core.Optional(i32).None();
}

class Error {
  var code: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(2000 + self.code); }
  }
}
impl i32 as Core.ImplicitAs(Error) {
  fn Convert(self) -> Error { return {.code = self}; }
}

class Outcome {
  var value: i32;
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = Error {
  fn Branch(self) -> Core.ControlFlow(i32, Error);
  fn FromBreak(e: Error) -> Self { return {.value = e.code + 30}; }
}

fn Check(id: i32) -> Core.Result(i32, i32) {
  if (id < 8) { return Core.Result(i32, i32).Success(id); }
  return Core.Result(i32, i32).Failure(id);
}
fn ConvertError(id: i32) -> Outcome { return {.value = Check(id)? + 30}; }

fn Run() -> i32 {
  InitializeVar(5);
  InitializeVar(2);
  Core.Print(30);
  Core.Print(ConvertError(7).value);
  Core.Print(ConvertError(8).value);
  return 0;
}
