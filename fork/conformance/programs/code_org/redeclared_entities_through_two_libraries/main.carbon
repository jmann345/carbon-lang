// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   105
//   10
//   105
//   201
//   1
//   107
//
// Each class, interface, `impl` and function in `lib` has a declaration before
// its definition. An object that comes through `mid` has the class that `lib`
// names, and its `impl`s.

import Core library "io";
import library "mid";
import library "lib";

fn Run() {
  let length: Length = MakeLength(5);
  Core.Print(SizeOf(length));
  Core.Print(length.Doubled());
  Core.Print(SizeInMid(length));
  let box: Box(i32) = MakeBox(6);
  Core.Print(SizeOf(box));
  Core.Print(box.Count());
  Core.Print(SizeInMid({.n = 7}));
}
