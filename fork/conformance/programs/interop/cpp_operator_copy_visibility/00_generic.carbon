// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "generic";

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}
