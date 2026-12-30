// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Core library "io";

class Watched(T: type) {
  var id: i32;
}

impl forall [T: type] Watched(T)* as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self->id)); }
}
