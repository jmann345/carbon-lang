// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Atlas library "caller";

import Core library "io";
import library "types";
import Relay;

private class Mark { var n: i32; }

impl Cell(Mark) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.value.n); }
}

fn Check() {
  var unused wrapper: Relay.Wrapper = Relay.Make(5);
  var unused own: Cell(Mark) = {.value = {.n = 7}};
}
