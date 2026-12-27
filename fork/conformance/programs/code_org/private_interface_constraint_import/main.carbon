// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// The public functions constrain T with different private interfaces.
// Instantiating both with i32 must select each library's own impl.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CallA(i32));
  Core.Print(CallB(i32));
}
