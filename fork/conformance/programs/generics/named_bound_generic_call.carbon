// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42

// A runtime wrapper would incorrectly lose the ability to call a checked generic.
fn Scale(generic N: i32) -> i32 { return N * 6; }

fn Run() -> i32 {
  let generic Width: i32 = 7;
  var unused row: array(i32, Width);
  return Scale(Width);
}
