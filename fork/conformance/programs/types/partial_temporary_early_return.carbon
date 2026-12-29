// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an object of type `partial T` that is never converted to `T` is destroyed without the `Core.DestroyImpl` of `T`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   300
//
// `?` returns before the first argument is converted. The object is destroyed
// all the same, exactly once (docs/design/ownership.md).

import Core library "io";

base class Shape {
  var id: i32;
  fn Make(id: i32) -> partial Self {
    Core.Print(id);
    return {.id = id};
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Fail(code: i32) -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Failure(code);
}
fn Use(shape: Shape, n: i32) -> i32 { return shape.id + n; }

fn UseBoth() -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Success(Use(Shape.Make(1), Fail(3)?));
}

fn Run() {
  match (UseBoth()) {
    case .Success(n: i32) => { Core.Print(n); }
    case .Failure(code: i32) => { Core.Print(code * 100); }
  }
}
