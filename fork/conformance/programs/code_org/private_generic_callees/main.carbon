// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   4
//   3
//
// The instantiating file needs both private generic callees. Reverse
// instantiation order for the second type.

import Core library "io";
import library "lib1";
import library "lib2";

fn Run() {
  Core.Print(Call1(1 as i32, 2 as i32));
  Core.Print(Call2(1 as i32, 2 as i32));
  Core.Print(Call2(3 as i64, 4 as i64) as i32);
  Core.Print(Call1(3 as i64, 4 as i64) as i32);
}
