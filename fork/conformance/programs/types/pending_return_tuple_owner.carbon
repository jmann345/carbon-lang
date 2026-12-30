// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   203
//   -9
//   34
//   -4
//   -3
//   103
//   203
//   -9
//   34
//   -4
//   -3
//   103
//   203
//   -9
//   35
//   -5
//   -3
//
// Copy the first element in the predecessor of both arms. The source
// dies with its new value before Show. The two elements of the result
// belong to the caller and die after Show in reverse order.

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

fn Edit(ref x: Stamp, n: i32) -> i32 {
  Core.Print(200 + x.n);
  x.n = 9;
  return n;
}

fn Make(n: i32) -> Stamp { return {.n = n}; }

fn Explicit(left: bool) -> (Stamp, Stamp) {
  var x: Stamp = {.n = 3};
  return (x, Make(if left then Edit(ref x, 4) else Edit(ref x, 5)));
}

fn Deduced(left: bool) -> auto {
  var x: Stamp = {.n = 3};
  return (x, Make(if left then Edit(ref x, 4) else Edit(ref x, 5)));
}

fn Show(pair: (Stamp, Stamp)) { Core.Print(10 * pair.0.n + pair.1.n); }

fn Run() {
  Show(Explicit(true));
  Show(Deduced(true));
  Show(Deduced(false));
}
