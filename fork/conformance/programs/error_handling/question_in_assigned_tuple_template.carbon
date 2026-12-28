// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: COMPILE-FAIL a template that assigns a tuple with an object of a type that is passed by copy, whose category depends on a parameter, and a `?` crashes the compiler in lowering
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// The `?` continues with the value of `o`, and the assignment is done as in a
// function without a template (docs/design/error_handling.md, "Semantics and
// desugaring").

import Core library "io";

fn Id(n: i32) -> i32 { return n; }
class Meters {
  adapt i32;
  impl as Core.Copy { fn Op(self) -> Self { return Id(self as i32) as Meters; } }
}
class Number { var n: i32; }
impl Number as Core.As(Meters) {
  fn Convert(self) -> Meters { return Id(self.n) as Meters; }
}

fn Assign[template T: type](x: T, o: Core.Optional(i32)) -> Core.Optional(i32) {
  var t: (Meters, i32) = (Id(0) as Meters, 1);
  t = (x as Meters, o?);
  return Core.Optional(i32).Some(t.0 as i32);
}

fn Run() {
  let three: Number = {.n = 3};
  Core.Print(Assign(three, Core.Optional(i32).Some(5)).Get());
}
