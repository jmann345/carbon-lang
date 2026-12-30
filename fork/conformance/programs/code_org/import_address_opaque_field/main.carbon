// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   29
//   31
//
// The library exposes the address of the second field of Box.
// Only its implementation knows the layout of Hidden. Replacing the
// pointer through the alias leaves its neighbor intact.

import Core library "io";
import library "owner";

fn Run() {
  Core.Print(Read(*Slot));
  *Slot = Second();
  Core.Print(ReadCurrent());
  Core.Print(box.tag);
}
