// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   325
//   24
//   5
//
// Each file owns a different non-instance W.G. Two have a separate
// declaration and definition. Third also calls the other public functions.

import Core library "io";
import library "steps";

fn Run() {
  Core.Print(Third(4));
  Core.Print(Second(4));
  Core.Print(First(4));
}
