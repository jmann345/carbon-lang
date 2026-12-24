// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL in a template, the compiler crashes on a dependent object that is converted by `as` to its own class, if that adapts a tuple or a struct
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// A conversion by `as` to the type that the operand has already does nothing
// (docs/design/expressions/as_expressions.md), also for a class that adapts a
// tuple.

import Core library "io";

class Pair {
  adapt (i32, i32);
  fn Sum(self) -> i32 {
    let pair: (i32, i32) = self as (i32, i32);
    return pair.0 + pair.1;
  }
}
fn Numbers() -> (i32, i32) { return (1, 2); }
class Maker {
  fn Make(unused self) -> Pair { return Numbers() as Pair; }
}

fn Call[template T: type](maker: T) {
  let pair: Pair = maker.Make() as Pair;
  Core.Print(pair.Sum());
}

fn Run() -> i32 {
  let maker: Maker = {};
  Call(maker);
  return 0;
}
