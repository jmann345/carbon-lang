// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   9
//
// Generic functions of a library make adapters of a class with virtual functions
// from their parameter. The object is a constant that has the vtable pointer of
// the adapted class, which this file doesn't use for anything else.

import Core library "io";
import library "lib";

fn Run() -> i32 {
  Core.Print(GetField(7));
  Core.Print(Call(8));
  Core.Print(CallGeneric(9));
  return 0;
}
