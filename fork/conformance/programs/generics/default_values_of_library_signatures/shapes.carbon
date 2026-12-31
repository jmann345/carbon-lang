// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

interface Scaled(N: i32) {
  fn Scale(self, by: i32 = N) -> i32;
  fn Area(self, (a: i32, b: i32) = (N, 2), c: i32 = N) -> i32;
}

base class Grid(N: i32) {
  virtual fn Cell(unused self, (x: i32, y: i32), step: i32 = N,
                  var count: i32 = 9) -> i32 {
    count += step;
    return x + y + count;
  }
}
