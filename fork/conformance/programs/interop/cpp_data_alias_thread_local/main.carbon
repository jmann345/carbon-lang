// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   41
//
// Both reads and the write take place on the same thread.

import Core library "io";
import Cpp;
import library "owner";

fn Run() {
  Core.Print(Shared);
  Shared = 41;
  Core.Print(ReadInOwner());
}
