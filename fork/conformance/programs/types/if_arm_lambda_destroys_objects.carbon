// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   -3
//   1003
//   4
//   -4
//   1004
//
// A lambda in an arm of an `if` expression is a function of its own. The objects
// that its body makes are destroyed at the end of its statement, or before it
// returns the value after `=>`.

import Core library "io";

class Handle {
  adapt i32;
  fn Get(self) -> i32 { return self as i32; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-(self as i32)); } }
}
fn Same(n: i32) -> i32 { return n; }
fn Open(n: i32) -> Handle { return Same(n) as Handle; }
fn Use(handle: Handle) -> i32 {
  Core.Print(handle.Get());
  return 1000 + handle.Get();
}

fn Terse(c: bool) -> i32 {
  return if c then (fn (n: i32) => Use(Open(n)))(3) else 5;
}
fn Block(c: bool) -> i32 {
  return if c then (fn (n: i32) -> i32 { return Use(Open(n)); })(4) else 5;
}

fn Run() {
  Core.Print(Terse(true));
  Core.Print(Block(true));
}
