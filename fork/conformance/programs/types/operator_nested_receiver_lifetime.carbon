// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   6
//   86
//   -6
//   -8
//   7
//   5
//   4
//   -5
//   -7
//   7
//   5
//   -5
//   -7
//
// The right operand selects the overload. Both pending receivers must
// survive the inner operation and die exactly once, in reverse order,
// also when the question mark bypasses both operations.

import Core library "io";

class Token {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(n: i32) -> Token {
  Core.Print(n);
  return {.id = n};
}

impl Token as Core.SubWith(Token) where .Result = i32 {
  fn Op(self, other: Token) -> i32 { return 10 * self.id + other.id; }
}

impl Token as Core.SubWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.id - other; }
}

fn Nested(input: Core.Optional(i32)) -> Core.Optional(i32) {
  Core.Print(Make(7) - (Make(5) - input?));
  return Core.Optional(i32).None();
}

fn Run() {
  Core.Print(Make(8) - Make(6));
  Nested(Core.Optional(i32).Some(2));
  Nested(Core.Optional(i32).None());
}
