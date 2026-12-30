// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   102
//   2
//   1112
//   -2
//   -1
//
// The same reader initializes two integers and supplies a reference.
// Both conversions precede Make. Observe needs the original reference
// and the separate variable. Neither reader is changed or copied.

import Core library "io";

class Reader {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

fn Make(n: i32) -> Reader {
  Core.Print(100 + n);
  return {.n = n};
}

impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(self.n);
    return self.n;
  }
}

fn Observe(a: i32, ref r: Reader, ref b: i32, c: i32) {
  Core.Print(1000 * a + 100 * r.n + 10 * b + c);
}

fn Run() {
  var source: Reader = {.n = 1};
  let (a: i32, ref r: Reader, var b: i32, c: i32) =
      (source, source, source, Make(2));
  Observe(a, ref r, ref b, c);
}
