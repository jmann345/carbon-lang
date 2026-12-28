// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 42

import library "bridge";

fn Run() -> i32 {
  return Pick(false, true, 19) + Pick(3 as i32, false, 21);
}
