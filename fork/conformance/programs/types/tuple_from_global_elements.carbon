// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a tuple literal whose elements are elements of a file-scope variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//
// A tuple is made from the elements of a tuple at file scope. An element of a
// durable reference is a durable reference, wherever the variable is
// (docs/design/values.md, "Durable reference expressions").

import Core library "io";

fn Seed(n: i32) -> i32 { return n; }

var pair: (i32, i32) = (Seed(1), Seed(2));

fn Run() -> i32 {
  var swapped: (i32, i32) = (pair.1, pair.0);
  Core.Print(swapped.0);
  Core.Print(swapped.1);
  return 0;
}
