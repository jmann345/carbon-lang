// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   100
//   2
//   -20
//   101
//   3
//   -30
//   102
//
// docs/design/values.md, "Type conversions": "A type conversion of an expression
// with primitive extended type to a compatible type just re-interprets the
// expression's result with a new type, so it requires no run-time work, and has
// the same category as the input expression." So the object that a call returns
// has the type that it is converted to, and is destroyed as an object of that
// type, once.

import Core library "io";

class Handle {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      let id: i32 = self as i32;
      Core.Print(-id);
    }
  }
}
class Other {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      let id: i32 = self as i32;
      Core.Print(-10 * id);
    }
  }
}

fn Same(id: i32) -> i32 { return id; }
fn Make(id: i32) -> Handle {
  Core.Print(id);
  return Same(id) as Handle;
}
fn Use(unused n: i32) {}
fn UseOther(unused other: Other) {}

fn Run() -> i32 {
  Use(Make(1) as i32);
  Core.Print(100);
  UseOther(Make(2) as Other);
  Core.Print(101);
  Make(3) as Other;
  Core.Print(102);
  return 0;
}
