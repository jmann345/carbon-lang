// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "math";

private fn Adjust(x: i32) -> i32 { return x - 7; }

fn Minus(x: i32) -> i32 { return Adjust(x); }
