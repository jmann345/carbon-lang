// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the checker aborts while determining whether a constant in this specialization is symbolic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   67
//   13
//   0
//   13
//   67
//
// The outer specific binds T to an integer type. The inner one binds U to
// Box(T). Preserve the receiver's address and compute 3 * (2 * x + 1) - 2.

import Core library "io";

eval fn Pack[U: type](p: U*, n: i32) -> (U*, i32) {
  return (p, 3 * n - 2);
}

class Box(T: type) {
  var n: T;
  musteval fn Annotate(ref self, x: i32) -> (Box(T)*, i32) {
    return Pack(&self, 2 * x + 1);
  }
}

fn Check[T: type](a: (Box(T)*, i32), b: (Box(T)*, i32)) {
  Core.Print(if a.0 == b.0 then 1 else 0);
  Core.Print(a.1);
  Core.Print(b.1);
}

fn Run() {
  Check(({.n = 5} as Box(i32)).Annotate(11),
        ({.n = 5} as Box(i32)).Annotate(2));
  Check(({.n = 5} as Box(i64)).Annotate(2),
        ({.n = 5} as Box(i64)).Annotate(11));
}
