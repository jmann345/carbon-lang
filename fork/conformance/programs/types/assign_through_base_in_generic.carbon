// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// KNOWN-FAIL: OUTPUT-MISMATCH replacing a base with a fixed layout in a checked generic installs the temporary's virtual table, also with the proof of `Core.Movable`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   2
//
// The base gains the new data. The call still has a D as its receiver. `Require`
// shows that the generic has the proof, because no part of B depends on T.

import Core library "io";

base class B(T: type) {
  var n: i32;
  virtual fn Id(unused self) -> i32 { return 1; }
}

class D {
  extend base: B(i32);
  override fn Id(unused self) -> i32 { return 2; }
}

fn Require[T: Core.Movable](unused p: T*) {}

fn Set[T: type](p: B(T)*, n: i32) {
  Require(p);
  *p = {.n = n};
}

fn Call(p: B(i32)*) -> i32 { return p->Id(); }

fn Run() -> i32 {
  var d: D = {.base = {.n = 1}};
  let p: B(i32)* = &d;
  Set(p, 7);
  Core.Print(d.n);
  Core.Print(Call(p));
  return 0;
}
