// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   14
//   4
//   8
//
// Both files instantiate the same two specifics of their own Group.W.
// Link-time selection of one file's G for both files changes the values.

import Core library "io";
import library "groups";

fn Run() {
  Core.Print(Left(10));
  Core.Print(Right(10));
  Core.Print(Right(Left(10)));
}
