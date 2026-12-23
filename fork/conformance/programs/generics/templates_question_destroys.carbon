// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2005
//   4
//   1004
//   2004
//   1001
//   8
//   2008
//   2004
//   2003
//   1001
//   103
//   2103
//   2001
//   1001
//   101
//   2101
//   0
//   5
//   2005
//   1000
//   5
//   2004
//   1001
//   9
//   2009
//   4
//   2004
//   1000
//   2003
//   1001
//   103
//   2103
//   0
//   2007
//   7
//   3002
//   2002
//   -2
//
// In a template, both paths of `?` on an operand that depends on a parameter
// destroy each object once and in the order of other code: the operand's
// result, the variables in scope, and the error that is converted for the
// return type, which only the failure path makes. Two cases are wrong here as in
// other code and have programs of their own: an object that the same expression
// made before the `?` (error_handling/question_destroys_made_objects.carbon),
// and a variable whose initializer holds the `?`
// (error_handling/question_destroys_uninitialized_part.carbon).

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
fn Make(id: i32) -> Object { return {.id = id}; }

class Outcome {
  var ok: bool;
  var value: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(2000 + self.value); }
  }
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = i32 {
  fn Branch(self) -> Core.ControlFlow(i32, i32) {
    if (self.ok) { return Core.ControlFlow(i32, i32).Continue(self.value); }
    return Core.ControlFlow(i32, i32).Break(self.value);
  }
  fn FromBreak(b: i32) -> Self { return {.ok = false, .value = b + 100}; }
}
fn Check(id: i32) -> Outcome { return {.ok = id > 3, .value = id}; }

class Error {
  var code: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(3000 + self.code); }
  }
}
impl i32 as Core.ImplicitAs(Error) {
  fn Convert(self) -> Error { return {.code = self}; }
}
class Report {
  var value: i32;
}
impl Report as Core.Try where .ContinueType = i32 and .BreakType = Error {
  fn Branch(self) -> Core.ControlFlow(i32, Error);
  fn FromBreak(e: Error) -> Self { return {.value = -e.code}; }
}

fn Statements[template T: type](x: T) -> Outcome {
  var a: Object = Make(1);
  Check(x)?;
  if (a.id == 1) {
    let id: i32 = Check(x - 1)?;
    var b: Object = Make(id);
    Core.Print(b.id);
  }
  return Check(8);
}

fn Loop[template T: type](x: T) -> Outcome {
  for (i: i32 in Core.Range(2)) {
    var b: Object = Make(i);
    Core.Print(b.id + Check(x - i)?);
  }
  return Check(9);
}

fn ConvertError[template T: type](x: T) -> Report {
  return {.value = Check(x)?};
}

fn Run() -> i32 {
  Core.Print(Statements(5 as i32).value);
  Core.Print(Statements(4 as i16).value);
  Core.Print(Statements(1 as i32).value);
  Core.Print(0);
  Core.Print(Loop(5 as i32).value);
  Core.Print(Loop(4 as i32).value);
  Core.Print(0);
  Core.Print(ConvertError(7 as i32).value);
  Core.Print(ConvertError(2 as i32).value);
  return 0;
}
