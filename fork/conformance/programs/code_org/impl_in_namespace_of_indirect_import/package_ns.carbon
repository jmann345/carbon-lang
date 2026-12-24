// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package NS library "package_ns";

import Core library "io";

class Owner {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(1000 + self.n); } }
}
