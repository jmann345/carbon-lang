// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "middle";

import library "node";

base class Middle(U: type) {
  extend base: Leaf(U);
  override fn Kind(unused self) -> i32 { return 2; }
  virtual fn Extra(unused self) -> i32 { return 3; }
}
