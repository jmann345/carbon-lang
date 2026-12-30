// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: separate declaration and definition
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   7
//   4
//   7
//   5
//   7
//   6
//   7
//
// Omission of the return clause and an explicit empty tuple have the same
// effect on a caller. Discarding the result still evaluates the call once.

import Core library "io";

fn Implicit(id: i32);
fn Explicit(id: i32) -> ();

fn Take(unused x: ()) { Core.Print(7); }

fn Select(c: bool) {
  Take(if c then Implicit(5) else Explicit(6));
}

fn Implicit(id: i32) { Core.Print(id); }
fn Explicit(id: i32) -> () {
  Core.Print(id);
  return ();
}

fn Run() {
  Implicit(1);
  Explicit(2);
  Take(Implicit(3));
  Take(Explicit(4));
  Select(true);
  Select(false);
}
