// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shape";

fn Second() -> i32 {
  return 2;
  class Local {
    extend base: Shape;
    override fn Sides(unused self) -> i32 { return -1; }
  }
  var local: Local = {.base = {}};
  return local.Sides();
}
