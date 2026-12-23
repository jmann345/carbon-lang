// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Packages
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   10
//   20
//
// Two packages have a library of the same name with the same private names.

import Core library "io";
import Left library "item";
import Right library "item";

fn Run() -> i32 {
  Core.Print(Left.Make().Get());
  Core.Print(Right.Make().Get());
  Left.next_id = 10;
  Right.next_id = 20;
  Core.Print(Left.Make().Get());
  Core.Print(Right.Make().Get());
  return 0;
}
