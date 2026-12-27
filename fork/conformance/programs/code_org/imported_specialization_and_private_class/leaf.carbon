// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "leaf";

import Core library "io";
import library "types";

class Mark { var n: i32; }

impl Cell(Mark) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.value.n); }
}
