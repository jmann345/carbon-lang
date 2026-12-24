// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: LINK-FAIL a class of a library that is only imported through another one can have another scope here than there, so a function with it in its name isn't found
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// This file imports `shape` and not `owner`. The impls in `owner` destroy the
// objects, the second one for one specific of a generic class.

import library "shape";

fn DestroyOwner() { var unused owner: HasOwner = MakeOwner(); }
fn DestroyCell() { var unused cell: HasCell = MakeCell(); }

fn Run() {
  DestroyOwner();
  DestroyCell();
}
