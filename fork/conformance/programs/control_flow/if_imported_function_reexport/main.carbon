// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 42

import library "bridge";

fn Pick(choose: bool, n: i32) -> i32 {
  return (if choose then Step else Again)(n);
}

fn Run() -> i32 { return Pick(true, 19) + Pick(false, 21); }
