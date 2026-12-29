// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

eval fn Twice(n: i32) -> i32 { return n * 2; }
class Buffer(N: i32) { var data: array(i32, Twice(N)); }

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  // The file that makes the object can't import this signature.
  virtual fn Save(unused self, unused buffer: Buffer(2)*) {}

  fn Make(n: i32) -> partial Self {
    return ({.n = n} as Self) as (partial Self);
  }
}
