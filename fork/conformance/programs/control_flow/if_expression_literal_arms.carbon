// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// KNOWN-FAIL: COMPILE-FAIL an `if` expression whose two arms are character or real literals is rejected
// EXPECT-EXIT: 121
//
// The arms of an `if` expression can be character or float literals, as they
// are integer literals in the first example of docs/design/expressions/if.md,
// "Syntax": they are arbitrary expressions. The code of 'y' is 121.

fn YesNo(b: bool) -> char { return if b then 'y' else 'n'; }

fn Rate(reduced: bool) -> f64 { return if reduced then 0.5 else 1.5; }

fn Run() -> i32 {
  if (Rate(true) < Rate(false)) { return (YesNo(true) as u8) as i32; }
  return 1;
}
