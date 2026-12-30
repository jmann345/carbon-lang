// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// KNOWN-FAIL: OUTPUT-MISMATCH the right operand destroys its temporary before Show uses the result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   1000
//   -3
//   50
//   1000
//   60
//   70
//   2000
//   50
//   4
//   1000
//   -4
//   60
//
// The right operand constructs an object only when evaluated. Show must
// print before its destructor. Each skipped operand is silent.

import Core library "io";
class Res { var n: i32; impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } } }
fn Make(n: i32) -> Res { return {.n = n}; }
fn IsBig(r: Res) -> bool { Core.Print(r.n); return r.n > 0; }
fn Show(b: bool) { if (b) { Core.Print(1000); } else { Core.Print(2000); } }
fn Go(a: bool) {
  Show(a and IsBig(Make(3))); Core.Print(50);
  Show(a or IsBig(Make(4))); Core.Print(60);
}
fn Run() { Go(true); Core.Print(70); Go(false); }
