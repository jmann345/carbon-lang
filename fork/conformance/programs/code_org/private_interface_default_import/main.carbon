// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//   11
//   3
//
// Instantiate each private interface's default function here and in its
// defining library. Both calls must use that library's implementation of N.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(Calla(i32));
  Core.Print(Callb(i32));
  Core.Print(Owna());
  Core.Print(Ownb());
}
