// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private overload fn Pick(x: i32) -> i32 { return x + 1; }
private overload fn Pick(unused b: bool) -> i32 { return 2; }

fn CallA(generic N: i32) -> i32 { return 10 * Pick(N) + Pick(true); }
