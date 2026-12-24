// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "impls";

import Core library "io";

class Box(T: type) { var t: T; }
class Cell(T: type) { var t: T; }
class Mark { var n: i32; }

class InClass {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}
class AfterClass { var n: i32; }
impl AfterClass as Core.DestroyImpl { fn Op(ref unused self) {} }
impl Cell(Mark) as Core.DestroyImpl { fn Op(ref unused self) {} }
class Generic(T: type) {
  var t: T;
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(1); } }
}
