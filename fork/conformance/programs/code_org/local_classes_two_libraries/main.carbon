// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   11
//   21
//   12
//   22
//   13
//   23
//
// Functions of two libraries and of this file have classes with the same name.
// This file and the library each compile the generic function of the library, and
// both use the same class.

import Core library "io";
import library "a";
import library "b";

fn Get() -> i32 {
  class Local { fn Get() -> i32 { return 3; } }
  return Local.Get();
}

fn Run() -> i32 {
  Core.Print(GetA());
  Core.Print(GetB());
  Core.Print(Get());
  Core.Print(NextA(1 as i32));
  Core.Print(NextB(1 as i32));
  Core.Print(NextInA());
  Core.Print(NextInB());
  Core.Print(NextA(1 as i32));
  Core.Print(NextB(1 as i32));
  return 0;
}
