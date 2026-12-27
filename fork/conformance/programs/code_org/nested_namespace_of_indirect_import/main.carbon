// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   9
//
// Both callers reach Detail.Inner.Owner through "box". They must find the
// same destructor from inside the Shapes package and from outside it.

import Shapes library "box";
import Shapes library "use";

fn Run() {
  Shapes.DestroyBox();
  var unused box: Shapes.Box = Shapes.Make(9);
}
