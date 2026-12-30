// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH both instantiations share W.n and print 1, 11, 12
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   10
//   2
//
// W has no parameters of its own. Its type still depends on F's argument.
// The second call with i32 must find the first call's variable again.

import Core library "io";

fn F(generic T: type, add: i32) -> i32 {
  class W { static var n: i32 = 0; }
  W.n = W.n + add;
  return W.n;
}

fn Run() {
  Core.Print(F(i32, 1));
  Core.Print(F(i64, 10));
  Core.Print(F(i32, 1));
}
