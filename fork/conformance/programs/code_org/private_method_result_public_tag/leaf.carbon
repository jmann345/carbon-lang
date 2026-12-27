// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "leaf";

import Core library "io";
import library "types";

// Only the first declaration specifies access.
private class Tag;
class Tag { var n: i32; }

impl Cell(Tag) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.value.n); }
}

class Holder {
  var n: i32;
  fn Get(self: Self) -> Cell(Tag) { return {.value = {.n = self.n}}; }
}
