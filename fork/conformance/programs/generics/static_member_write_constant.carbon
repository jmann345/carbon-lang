// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   9
//
// The initializer of b writes the same a that Run reads.

import Core library "io";
fn Set(p: i32*) -> i32 { *p = 9; return 7; }
class G(T: type) {
  static var a: i32 = 5;
  static var b: i32 = Set(&a);
}
fn Run() { Core.Print(G(i32).b); Core.Print(G(i32).a); }
