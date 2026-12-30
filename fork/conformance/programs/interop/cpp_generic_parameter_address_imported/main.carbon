// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -11
//   1011
//   -12
//   1012
//   2003
//   -113
//   113
//   3
//   -3
//
// Take awards 1000 for receiving the factory's own result address. The
// named source keeps its address and value. Its copy prints 2003, and
// each destructor prints the negative of its object's final value.
// No declaration or call of Take in this file can force its emission.

import Core library "io";
import library "tickets";
import Cpp;

fn Run() {
  Core.Print(Fresh(true, 1));
  Core.Print(Fresh(9 as i32, 2));
  var original: Ticket = Make(3);
  Core.Print(Named(true, &original));
  Core.Print(original.id);
}
