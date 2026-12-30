// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

fn AddOne(a: i32 = 41) -> i32 { return a + 1; }
fn Generic[T: type](unused x: T, b: i32 = 7) -> i32 { return b; }
