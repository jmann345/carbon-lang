// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   5
//   504
//   104
//
// This file has private functions with the names of public functions in a
// library that it doesn't import. A generic of the library between them calls
// the public ones.

import Core library "io";
import library "relay";

private fn F[T: Core.Copy](unused x: T, n: i32) -> i32 { return n + 500; }
private fn Plain(n: i32) -> i32 { return n + 100; }

fn Run() {
  Core.Print(CallF(1 as i32, 4));
  Core.Print(CallPlain(4));
  Core.Print(F(1 as i32, 4));
  Core.Print(Plain(4));
}
