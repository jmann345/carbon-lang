// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";
import Core library "io";
namespace NS;
namespace NS.Inner;
class NS.Inner.Owner {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.n); } }
}
fn NS.Inner.Get(o: NS.Inner.Owner) -> i32 { return o.n * 2; }
class NS.Box(T: Core.Copy) {
  var t: T;
  fn Get(self: Self) -> T { return self.t; }
}
