// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// This file sees `owner` through `shape`. The second destructor belongs to
// the specific `Cell(Out.Mark)` in `owner`.

import library "shape";

fn DestroyOwner() { var unused owner: HasOwner = MakeOwner(); }
fn DestroyCell() { var unused cell: HasCell = MakeCell(); }

fn Run() {
  DestroyOwner();
  DestroyCell();
}
