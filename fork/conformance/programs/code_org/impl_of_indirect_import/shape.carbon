// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import library "owner";

class Shape {
  var owner: Owner(i32);
  var cell: Cell(Mark);
  var sides: i32;
}

fn Make(sides: i32) -> Shape {
  return {
      .owner = {.value = 0}, .cell = {.value = {.number = 0}}, .sides = sides};
}
