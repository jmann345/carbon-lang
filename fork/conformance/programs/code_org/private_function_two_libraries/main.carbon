// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two libraries have a private function of the same name. The generic functions
// of the libraries are compiled in this file, and each calls the private
// function of its own library.

import Core library "io";
import library "a";
import library "b";

fn Run() -> i32 {
  Core.Print(PickA(1 as i32, 2 as i32));
  Core.Print(PickB(1 as i32, 2 as i32));
  return 0;
}
