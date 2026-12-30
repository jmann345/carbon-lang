// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL lowering the initializer reaches an assignment with the symbolic class argument N
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// The member type is concrete. The initial value depends on the argument.

import Core library "io";

class G(N: i32) { static var n: i32 = N; }

fn Run() {
  Core.Print(G(3).n);
  Core.Print(G(4).n);
}
