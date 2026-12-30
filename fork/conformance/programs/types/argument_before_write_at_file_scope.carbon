// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH at file scope the arguments are converted after the last one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//
// The first argument is converted before Bump changes the field.

import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 {
  c.n = 8;
  return 4;
}
fn Two(var a: i32, b: i32) -> i32 { return 10 * a + b; }

var cell: Cell = {.n = 3};
var result: i32 = Two(cell.n, Bump(ref cell));

fn Run() { Core.Print(result); }
