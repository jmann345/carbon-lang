// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "caller";

import Core library "io";
import library "types";
import library "wrapper";

private class Mine {
  class Tag { var n: i32; }
}

impl Cell(Mine.Tag) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.value.n); }
}

fn Check() {
  var wrapper: Wrapper = Make(5);
  var unused hidden: typeof(wrapper.holder.Get()) = wrapper.holder.Get();
  var unused own: Cell(Mine.Tag) = {.value = {.n = 7}};
}
