// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `FATAL` if a part of a tuple pattern has a default value that a conversion makes at run time
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//

import Core library "io";

class Meters { var n: i32; }
impl i32 as Core.ImplicitAs(Meters) {
  fn Convert(self) -> Meters { return {.n = self}; }
}

fn Add((a: i32, b: Meters = 5 as i32)) -> i32 { return a * 10 + b.n; }

fn Run() { Core.Print(Add((1, 3 as i32))); }
