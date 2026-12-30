// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   31
//   13
//   19
//
// The outer argument supplies the initial value. Both the outer and
// inner arguments contribute to the identity of the member.

import Core library "io";

class Outer(Start: i32) {
  class Inner(T: type) { static var n: i32 = Start; }
}

alias First = Outer(13).Inner(i32);

fn Run() {
  Core.Print(First.n);
  First.n = 31;
  Core.Print(Outer(13).Inner(i32).n);
  Core.Print(Outer(13).Inner(bool).n);
  Core.Print(Outer(19).Inner(i32).n);
}
