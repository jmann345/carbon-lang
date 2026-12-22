// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// KNOWN-FAIL: COMPILE-FAIL `'0' + digit` is rejected
// EXPECT-EXIT: 55
//
// A character literal plus a runtime integer is a `char`: `'0' + 7` is '7',
// whose code is 55 (docs/design/expressions/arithmetic.md, "Character types").

fn DigitChar(digit: i32) -> char { return '0' + digit; }

fn Run() -> i32 { return (DigitChar(7) as u8) as i32; }
