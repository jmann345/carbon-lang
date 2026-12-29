// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import library "shape";

fn Fourth() -> i32 {
  return 4;
  class Local {
    extend base: Shape;
    override fn Sides(unused self) -> i32 { return -1; }
  }
  var local: Local = {.base = {}};
  return local.Sides();
}
