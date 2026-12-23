// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   2008
//   38
//
// The error that `?` passes on is converted to the break type of the function's
// return type (docs/design/error_handling.md, "Error conversion"). The
// converted error is made only when `?` returns early, and destroyed only then.

import Core library "io";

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
fn Convert(id: i32) -> Outcome { return {.value = Check(id)? + 30}; }

fn Run() -> i32 {
  Core.Print(Convert(7).value);
  Core.Print(Convert(8).value);
  return 0;
}
