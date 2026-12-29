// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "slots";

import Core library "io";

class Token {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.id = self.id + 10}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

choice Slot(T: Core.Copy & Core.Destroy) {
  Empty,
  Full(key: Token, item: T)
}

fn Wrap[T: Core.Copy & Core.Destroy](key: Token, item: T) -> Slot(T) {
  return Slot(T).Full(key, item);
}
