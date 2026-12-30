// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   203
//   34
//   -4
//   -3
//   -9
//
// Both elements already have type Stamp. The first needs a copy before
// Edit changes the source. Edit initializes the second element directly.

import Core library "io";

class Stamp {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Stamp {
      Core.Print(100 + self.n);
      return {.n = self.n};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

fn Edit(ref x: Stamp) -> Stamp {
  Core.Print(200 + x.n);
  x.n = 9;
  return {.n = 4};
}

fn Run() -> i32 {
  var original: Stamp = {.n = 3};
  var pair: (Stamp, Stamp) = (original, Edit(ref original));
  Core.Print(10 * pair.0.n + pair.1.n);
  return 0;
}
