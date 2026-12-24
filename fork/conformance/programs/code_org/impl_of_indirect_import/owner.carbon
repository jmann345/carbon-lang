// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Core library "io";

class Owner(T: type) {
  var value: T;
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(1); }
  }
}

class Mark { var number: i32; }
class Cell(T: type) { var value: T; }
// The name of this function in the object file depends on `Mark`.
impl Cell(Mark) as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(2); }
}
