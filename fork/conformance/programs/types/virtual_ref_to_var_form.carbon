// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   5
//   23
//   3
//
// The base borrows its argument and its receiver. Each override that takes
// one by `form(var T)` must initialize its own object before modifying it.

import Core library "io";

base class Base {
  virtual fn Update(unused self, ref x: i32) { x = 1; }
  virtual fn Adjust(unused ref self, unused delta: i32) {}
}

class Derived {
  extend base: Base;
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.base = {}, .n = self.n}; }
  }
  override fn Update(unused self, x:? form(var i32)) {
    x = x + 10;
    Core.Print(x);
  }
  override fn Adjust(self:? form(var Self), delta: i32) {
    self.n += delta;
    Core.Print(self.n);
  }
}

fn Run() {
  var d: Derived = {.base = {}, .n = 3};
  var n: i32 = 5;
  let p: Base* = &d;
  p->Update(ref n);
  Core.Print(n);
  p->Adjust(20);
  Core.Print(d.n);
}
