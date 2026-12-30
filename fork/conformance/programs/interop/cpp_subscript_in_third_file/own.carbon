// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import library "x";

class Own {
  var n: i32;
}

impl X as Core.IndexWith(Own) where .ElementType = i32 {
  fn At(self, other: Own) -> i32 { return 100 + self.v + other.n; }
}
