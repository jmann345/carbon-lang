// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   102
//   -3
//   -2
//   -1
//
// Both the checked generic and the template copy Sub through Handle's
// Core.Copy. Each copy increments n. The three locals are destroyed once
// each, in reverse order.

import Core library "io";

class Handle {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.n);
      return {.n = self.n + 1};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
class Sub { extend adapt Handle; }

fn Open(n: i32) -> Handle { return {.n = n}; }
fn Dup[T: Core.Copy](x: T) -> T { return x.(Core.Copy.Op)(); }
fn DupTemplate[template T: type](x: T) -> T { return x; }

fn Run() {
  var a: Sub = Open(1) as Sub;
  var b: Sub = Dup(a);
  var unused c: Sub = DupTemplate(b);
}
