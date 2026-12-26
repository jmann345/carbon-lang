// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   100
//   2
//   -2
//   101
//   3
//   -3
//   102
//   4
//   103
//   -4
//   104
//   5
//   -5
//   105
//   6
//   -6
//   7
//   -7
//   106
//   8
//   9
//   -9
//   107
//   -8
//
// `Handle` adapts an integer, so its values are passed by copy. An object that a
// call returns is destroyed all the same, exactly once: as an argument, as the
// `self` of a call, when it is discarded, when a `let` holds it, in a tuple, in
// a generic function, in a condition, and in a template.

import Core library "io";

class Handle {
  adapt i32;
  fn Get(unused self, k: i32) -> i32 { return k; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      let id: i32 = self as i32;
      Core.Print(-id);
    }
  }
}

fn Same(id: i32) -> i32 { return id; }
fn Make(id: i32) -> Handle {
  Core.Print(id);
  return Same(id) as Handle;
}
fn MakeTuple(id: i32) -> (Handle,) {
  Core.Print(id);
  return (Same(id) as Handle,);
}
fn Use(unused handle: Handle, k: i32) -> i32 { return k; }
fn UseGeneric[T: Core.Destroy](unused value: T) {}

fn Hold() {
  let unused handle: Handle = Make(4);
  Core.Print(103);
}

fn CallTemplate[template T: type](unused type_of: T*) {
  let unused handle: T = Make(9);
}

fn Run() -> i32 {
  Use(Make(1), 0);
  Core.Print(100);
  Make(2).Get(0);
  Core.Print(101);
  Make(3);
  Core.Print(102);
  Hold();
  Core.Print(104);
  MakeTuple(5);
  Core.Print(105);
  UseGeneric(Make(6));
  if (Use(Make(7), 1) == 1) {
    Core.Print(106);
  }
  var variable: Handle = Make(8);
  CallTemplate(&variable);
  Core.Print(107);
  return 0;
}
