// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   3
//   -3
//   2
//   -2
//   1
//
// `D` extends the abstract `C`, which extends `B`. Destroying a `D` destroys
// its field, then its base as `partial C`: `C`'s `Core.DestroyImpl`, `C`'s
// field, then `C`'s base as `partial B`, which runs `B`'s `Core.DestroyImpl`
// and then destroys `B`'s field (docs/design/values.md, "Core.Destroy" and
// "Core.SubobjectDestroy").

import Core library "io";
class Noisy {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.n); } }
}
base class B { var b_noisy: Noisy; }
impl B as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-2); } }
abstract class C {
  extend base: B;
  var c_noisy: Noisy;
  abstract fn F(self: Self) -> i32;
}
impl C as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-3); } }
class D {
  extend base: C;
  var d_noisy: Noisy;
  override fn F(unused self: Self) -> i32 { return 7; }
}
fn Run() -> i32 {
  var d: D = {.base = {.base = {.b_noisy = {.n = 1}}, .c_noisy = {.n = 2}},
              .d_noisy = {.n = 3}};
  Core.Print(d.F());
  return 0;
}
