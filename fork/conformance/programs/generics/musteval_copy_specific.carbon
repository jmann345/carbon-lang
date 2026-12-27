// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the checker aborts while determining whether a constant in this specialization is symbolic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   7
//   3
//   9
//
// Selecting the same Copy implementation while resolving a specific and
// executing its body must give the same constant, including on a later call
// with a different value. No pointer or temporary projection is involved.

import Core library "io";

musteval fn CopyValue[T: Core.Copy](value: T) -> T { return value; }

fn Checked(generic T: Core.Copy, generic N: T) -> T {
  return CopyValue(N);
}

fn Run() {
  Core.Print(Checked(i64, 9) as i32);
  Core.Print(Checked(i32, 7));
  Core.Print(Checked(i64, 3) as i32);
  Core.Print(Checked(i64, 9) as i32);
}
