// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 42
// EXPECT-STDOUT:
//   1
//   1
//   2
//
// Only the second call needs the inner condition.

import Core library "io";
import library "step";

fn Trace(n: i32, result: bool) -> bool {
  Core.Print(n);
  return result;
}

fn Pick(choose: bool) -> i32 {
  return (if Trace(1, choose) then Step
          else (if Trace(2, false) then Step else Step))(20);
}

fn Run() -> i32 {
  let first: i32 = Pick(true);
  return first + Pick(false);
}
