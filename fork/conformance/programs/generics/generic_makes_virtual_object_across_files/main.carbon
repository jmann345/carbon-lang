// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   207
//   12
//   8
//
// Generic functions of a library make objects of classes with virtual functions
// from their parameter. This file doesn't use the classes for anything else. So it
// imports the vtable of a class that introduces its pointer before the class.

import Core library "io";
import library "lib";

fn Run() -> i32 {
  Core.Print(GetShape(7));
  Core.Print(GetSquare(7));
  Core.Print(GetBox(7));
  Core.Print(GetFieldOfAdapter(8));
  return 0;
}
