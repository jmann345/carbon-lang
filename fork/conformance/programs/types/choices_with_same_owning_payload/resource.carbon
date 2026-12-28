// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "resource";

import Core library "io";

class Resource {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 10}; }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

choice Imported { Some(r: Resource), None }
