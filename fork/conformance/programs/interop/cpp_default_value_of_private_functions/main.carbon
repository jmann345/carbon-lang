// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two libraries have a private function of the same name, with another default
// value each.

import Core library "io";
import library "first";
import library "second";

fn Run() {
  Core.Print(CallFirst());
  Core.Print(CallSecond());
}
