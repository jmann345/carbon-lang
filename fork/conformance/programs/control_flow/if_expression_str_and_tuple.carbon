// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes while lowering an `if` expression of type `str` or of a tuple type
// EXPECT-EXIT: 23
//
// An `if` expression selects a string or a tuple as it selects an integer: its
// arms are arbitrary expressions (docs/design/expressions/if.md, "Syntax").

fn YesNo(b: bool) -> str { return if b then "yes" else "no"; }

fn Larger(a: (i32, i32), b: (i32, i32)) -> (i32, i32) {
  return if a.0 > b.0 then a else b;
}

fn Run() -> i32 {
  return (YesNo(true).Size() as i32) + Larger((1, 10), (2, 20)).1;
}
