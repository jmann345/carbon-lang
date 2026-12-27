// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

private overload fn Pick(x: i32) -> i32 { return x + 3; }
private overload fn Pick(unused b: bool) -> i32 { return 4; }

fn CallB(generic N: i32) -> i32 { return 10 * Pick(N) + Pick(true); }
