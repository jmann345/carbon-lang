// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// KNOWN-FAIL: COMPILE-FAIL a `for` statement as the body of a pack expansion is not implemented
// EXPECT-EXIT: 42
//
// The body of a statement expansion is any statement, here a `for` loop over
// each argument (docs/design/variadics.md, "Pack expansions").

fn Total(... each row: array(i32, 2)) -> i32 {
  var total: i32 = 0;
  ... for (n: i32 in each row) { total += n; }
  return total;
}

fn Run() -> i32 { return Total((10, 20), (5, 7)); }
