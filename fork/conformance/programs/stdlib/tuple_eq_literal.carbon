// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL a tuple cannot be compared with a tuple literal
// EXPECT-EXIT: 10
//
// A tuple is compared with a tuple literal element by element: an `i32` with an
// integer literal (docs/design/tuples.md, "Operations performed field-wise").

fn IsOrigin(p: (i32, i32)) -> i32 { return if p == (0, 0) then 1 else 0; }

fn Run() -> i32 { return 10 * IsOrigin((0, 0)) + IsOrigin((0, 5)); }
