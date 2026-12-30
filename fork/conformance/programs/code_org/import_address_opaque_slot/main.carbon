// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   29
//
// The API and the client can read and write the pointer. Only the
// implementation file knows the layout of the object it points to.

import Core library "io";
import library "owner";

fn Run() {
  Core.Print(Read(*Slot));
  *Slot = Second();
  Core.Print(ReadCurrent());
}
