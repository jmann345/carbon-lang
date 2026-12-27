// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4000
//   -3
//   1
//   2
//   -1
//   1000
//   5
//   6
//   -5
//   2000
//   -6
//   -2
//
// Assigning to raw storage through `unsafe as` initializes the object, so
// nothing is destroyed (docs/design/README.md, "Unformed state"). Assigning to
// an adapter of `i32` with a destructor destroys the old value
// (docs/design/assignment.md), also inside a struct type that the assignment is
// the first to complete. An object prints its number when it is made and minus
// that when it is destroyed.

import Core library "io";

class Obj {
  var n: i32;
  fn Make(n: i32) -> Obj {
    Core.Print(n);
    return {.n = n};
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

class W {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

impl W as Core.Copy {
  fn Op(self) -> W = "primitive_copy";
}

fn MakeW(n: i32) -> W {
  Core.Print(n);
  return n as W;
}

// The first use of `{.a: W}` in this file: the assignment completes the type.
fn Reassign(p: {.a: W}*) { *p = {.a = MakeW(6)}; }

fn Raw() {
  var m: Core.MaybeUnformed(Obj);
  m unsafe as Obj = Obj.Make(3);
  Core.Print(4000);
  Core.SelfDestruct(ref (m unsafe as Obj));
}

fn Adapter() {
  var a: W = MakeW(1);
  a = MakeW(2);
  Core.Print(1000);
  var s: {.a: W} = {.a = MakeW(5)};
  Reassign(&s);
  Core.Print(2000);
}

fn Run() -> i32 {
  Raw();
  Adapter();
  return 0;
}
