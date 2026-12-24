// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "mid";

import library "deep";

class Mid {
  var deep: Deep(i32);
  fn Ref(ref self) -> Deep(i32)* { return &self.deep; }
}
