// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Core library "io";

class Owner {
  var value: i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(1); } }
}

class Out {
  class Mark { var number: i32; }
}
class Cell(T: type) { var value: T; }
// The name of this function in the object file depends on `Out.Mark`.
impl Cell(Out.Mark) as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(2); }
}
