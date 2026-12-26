// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes if an object of an adapter of a tuple or struct is copied into a `var` parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// A `var` parameter is a new object (docs/design/values.md, "Binding patterns and
// local variables with `let` and `var`"), which is a copy of an argument that
// exists already. An adapter of a tuple is copied like the tuple.

import Core library "io";

class Pair { adapt (i32, i32); }

fn Print(var pair: Pair) {
  Core.Print((pair as (i32, i32)).0 + (pair as (i32, i32)).1);
}

fn Run() -> i32 {
  let elements: (i32, i32) = (1, 2);
  var pair: Pair = elements as Pair;
  Print(pair);
  return 0;
}
