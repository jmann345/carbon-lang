// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//   1
//   17
//   17
//   2
//
// The implementation file owns both the ordinary and the generic call.
// This client imports only the ordinary public entry points.

import Core library "io";
import library "tickets";

fn Run() -> i32 {
  Core.Print(Direct(2));
  Core.Print(Last());
  Core.Print(Count());
  Core.Print(Indirect(7));
  Core.Print(Last());
  Core.Print(Count());
  return 0;
}
