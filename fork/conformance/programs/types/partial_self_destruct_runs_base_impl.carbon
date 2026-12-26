// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   -2
//   1
//   0
//   3
//   -2
//   1
//
// `Core.SelfDestruct` on a `partial D` destroys `D`'s field, then its base as
// `partial B`, which runs `B`'s `Core.DestroyImpl` and then destroys `B`'s field
// (docs/design/values.md, "Core.Destroy" and "Core.SubobjectDestroy"). The last
// three lines are `d` itself, destroyed at the end of `Run`.

import Core library "io";

class Noisy {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.n); }
  }
}

base class B {
  var b_noisy: Noisy;
}

impl B as Core.DestroyImpl {
  fn Op(unused ref self) { Core.Print(-2); }
}

base class D {
  extend base: B;
  var d_noisy: Noisy;
}

fn Kill(ref p: partial D) { Core.SelfDestruct(ref p); }

fn Run() -> i32 {
  var d: D = {.base = {.b_noisy = {.n = 1}}, .d_noisy = {.n = 3}};
  Kill(ref d);
  Core.Print(0);
  return 0;
}
