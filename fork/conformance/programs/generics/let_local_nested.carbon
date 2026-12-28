// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42

fn Run() -> i32 {
  let generic W: i32 = 4;
  fn Inner() -> i32 { return W * 10; }
  return Inner() + 2;
}
