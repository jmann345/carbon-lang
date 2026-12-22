// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// KNOWN-FAIL: COMPILE-FAIL a character plus an integer literal is rejected
// EXPECT-EXIT: 107
//
// A `char` plus an integer literal is a `char`: 32 after 'K' is 'k', whose code
// is 107 (docs/design/expressions/arithmetic.md, "Character types").

fn ToLower(upper: char) -> char { return upper + 32; }

fn Run() -> i32 { return (ToLower('K') as u8) as i32; }
