// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

class Square {
  extend base: Shape;
  var m: i32;
  override fn Get(self) -> i32 { return self.n + 100 * self.m; }
}

fn MakeAndGet(generic N: i32) -> i32 {
  let d: Square = {.base = {.n = N}, .m = 3};
  return d.Get();
}
