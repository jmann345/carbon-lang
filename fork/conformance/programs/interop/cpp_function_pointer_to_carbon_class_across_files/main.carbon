// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a C++ type that names a Carbon class is not translated to another file
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7

import Core library "io";
import library "library";
import Cpp;

fn Run() -> i32 {
  var c: C = {.n = 7};
  Core.Print(Apply(Get(), &c));
  return 0;
}
