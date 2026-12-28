// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// KNOWN-FAIL: COMPILE-FAIL at the start of a statement, `...and` is parsed as a `...` statement expansion, so the expression statement `...and Check(each n);` is rejected
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -2
//
// `...and` and `...or` are told apart from `...` by the next token
// (docs/design/variadics.md, "Pack expansions"), also where an expression
// statement starts: `...and Check(each n);` evaluates `Check` until it returns
// false.

import Core library "io";

fn Check(n: i32) -> bool { Core.Print(n); return n > 0; }

fn Run() -> i32 {
  Go(1, -2, 3);
  return 0;
}

fn Go(... each n: i32) {
  ...and Check(each n);
}
