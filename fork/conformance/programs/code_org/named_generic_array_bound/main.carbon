// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 6
//
// Only the checked constant crosses the library boundary.

import library "width";

fn Extent[N: Core.IntLiteral](unused p: array(i32, N)*) -> i32 { return N; }

fn Run() -> i32 {
  var slots: array(i32, Width);
  return Extent(&slots);
}
