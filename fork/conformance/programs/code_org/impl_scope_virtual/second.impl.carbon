// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shape";

private base class W {
  virtual fn G(ref self) -> i32 { return self.n + 3; }
  var n: i32;
}
private class D {
  extend base: W;
  override fn G(ref self) -> i32 { return self.base.n + 30; }
}

private fn Call(p: W*) -> i32 { return p->G(); }

fn CallSecond() -> i32 {
  var w: W = {.n = 0};
  var d: D = {.base = {.n = 1}};
  return Call(&w) + Call(&d as W*);
}
