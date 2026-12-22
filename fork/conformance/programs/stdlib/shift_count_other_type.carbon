// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// KNOWN-FAIL: COMPILE-FAIL a shift is rejected when its two operands have different integer types
// EXPECT-EXIT: 32
//
// The count of a shift may have another integer type than the shifted value: a
// `u64` shifted by an `i32` is a `u64`, the type of the first operand
// (docs/design/expressions/bitwise.md, "Integer types").

fn Bit(index: i32) -> u64 { return (1 as u64) << index; }

fn Run() -> i32 { return (Bit(8) >> (3 as i32)) as i32; }
