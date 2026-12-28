// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// A class specific uses the same symbolic argument as a function specific.

class Box(N: i32) {
  fn Get() -> i32 { return N; }
}

fn Run() -> i32 {
  let generic W: i32 = 42;
  return Box(W).Get();
}
