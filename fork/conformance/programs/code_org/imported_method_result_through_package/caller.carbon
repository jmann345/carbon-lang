// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "caller";

import Core library "io";
import library "types";
import Relay;

private class Tag { var n: i32; }

impl Cell(Tag) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.value.n); }
}

fn Check() {
  var wrapper: Relay.Wrapper = Relay.Make(5);
  var unused hidden: typeof(wrapper.holder.Get()) = wrapper.holder.Get();
  var unused own: Cell(Tag) = {.value = {.n = 7}};
}
