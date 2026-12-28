// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "leaf";

fn F[T: Core.Copy](x: T, unused n: i32) -> T { return x; }
fn Plain(n: i32) -> i32 { return n + 1; }
