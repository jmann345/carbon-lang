// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an object that an arm of an `if` expression makes is destroyed before its value is used, if its class adapts a generic adapter of `i32`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//
// The value of an `if` expression is the value of the arm that is evaluated
// (docs/design/expressions/if.md, "Semantics"). An object that the arm makes is
// destroyed at the end of the statement, after that value has been used.

import Core library "io";

class Number(T: Core.Copy) { adapt T; }

var is_open: i32 = 0;

// A handle of something that the destructor closes.
class Handle {
  adapt Number(i32);
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { is_open = 0; }
  }
}
fn Same(n: i32) -> i32 { return n; }
fn MakeNumber(n: i32) -> Number(i32) { return Same(n) as Number(i32); }
fn Open(n: i32) -> Handle {
  is_open = 1;
  return MakeNumber(n) as Handle;
}
fn Use(unused handle: Handle) { Core.Print(is_open); }
fn Yes() -> bool { return true; }

fn Run() -> i32 {
  Use(if Yes() then Open(8) else Open(9));
  Core.Print(is_open);
  return 0;
}
