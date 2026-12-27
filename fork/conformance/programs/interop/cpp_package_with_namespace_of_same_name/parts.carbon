// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Q library "parts";

namespace Q;

class First {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}
class Second {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}
class Q.Inner { var n: i32; }
