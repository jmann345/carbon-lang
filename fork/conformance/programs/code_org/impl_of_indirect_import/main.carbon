// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   1
//
// This file imports `shape` and not `owner`, but a `Shape` contains an object of a
// class in `owner`. At the end of `Run`, the impl in `owner` destroys it.

import Core library "io";
import library "shape";

fn Run() {
  var shape: Shape = Make(5);
  Core.Print(shape.sides);
}
