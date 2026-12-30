// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3648
//   3648
//   3648
//
// The tuple reads a before Middle changes it to 5. Its last element
// reads b before Right changes it to 9. The ordinary call, operator,
// and operator in the global initializer all take the same operands.

import Core library "io";

class State { var a: i32; var b: i32; }
class Delta { var n: i32; }

fn Middle(ref t: State) -> i32 {
  t.a = 5;
  return 6;
}

fn Right(ref t: State) -> Delta {
  t.a = 8;
  t.b = 9;
  return {.n = t.a};
}

fn Digits(p: (i32, i32, i32), d: Delta) -> i32 {
  return 1000 * p.0 + 100 * p.1 + 10 * p.2 + d.n;
}

impl (i32, i32, i32) as Core.AddWith(Delta) where .Result = i32 {
  fn Op(self, d: Delta) -> i32 { return Digits(self, d); }
}

var g: State = {.a = 3, .b = 4};
var result: i32 = (g.a, Middle(ref g), g.b) + Right(ref g);

fn Run() -> i32 {
  var x: State = {.a = 3, .b = 4};
  Core.Print(Digits((x.a, Middle(ref x), x.b), Right(ref x)));
  var y: State = {.a = 3, .b = 4};
  Core.Print((y.a, Middle(ref y), y.b) + Right(ref y));
  Core.Print(result);
  return 0;
}
