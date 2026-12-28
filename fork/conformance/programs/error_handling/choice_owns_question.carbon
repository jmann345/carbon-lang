// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   0
//   -7
//   0
//   3
//   0
//   -8
//   0
//
// `?` on a `Core.Result` of two classes continues with the success value or returns
// the error, and every copy on the way is destroyed once. The first number of a
// pair is the value or, for an error, -id; the second counts the objects left.

import Core library "io";

class Object {
  var id: i32;
  var live: i32*;
  impl as Core.Copy {
    fn Op(self) -> Self { ++*self.live; return {.id = self.id, .live = self.live}; }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { --*self.live; self.id = -1; } }
}
fn Make(id: i32, live: i32*) -> Object { ++*live; return {.id = id, .live = live}; }
class Error {
  var object: Object;
  impl as Core.Copy { fn Op(self) -> Self { return {.object = self.object}; } }
}
fn MakeError(id: i32, live: i32*) -> Error { return {.object = Make(id, live)}; }
alias Opened = Core.Result(Object, Error);
alias Doubled = Core.Result(i32, Error);

fn Open(id: i32, live: i32*) -> Opened {
  if (id > 5) { return Opened.Failure(MakeError(id, live)); }
  return Opened.Success(Make(id, live));
}
fn Double(id: i32, live: i32*) -> Doubled {
  let object: Object = Open(id, live)?;
  return Doubled.Success(object.id * 2);
}
fn Forward(id: i32, live: i32*) -> Opened { return Opened.Success(Open(id, live)?); }
fn ShowDouble(id: i32, live: i32*) {
  match (Double(id, live)) {
    case .Success(n: i32) => { Core.Print(n); }
    case .Failure(error: Error) => { Core.Print(-error.object.id); }
  }
}
fn ShowForward(id: i32, live: i32*) {
  match (Forward(id, live)) {
    case .Success(object: Object) => { Core.Print(object.id); }
    case .Failure(error: Error) => { Core.Print(-error.object.id); }
  }
}
fn Run() {
  var live: i32 = 0; ShowDouble(2, &live);
  Core.Print(live);
  ShowDouble(7, &live); Core.Print(live);
  ShowForward(3, &live); Core.Print(live);
  ShowForward(8, &live); Core.Print(live);
}
