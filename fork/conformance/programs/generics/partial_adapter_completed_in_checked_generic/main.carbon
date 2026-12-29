// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//
// This file lowers the specific of `Complete`, a function of a library without
// C++ code. A virtual function of the object calls a C++ function that this file
// doesn't have. The object was complete before it became `partial`.

import Core library "io";
import library "lib";
import library "wrap";

fn Run() {
  var wrap: Wrap(i32) = {.n = 1};
  var adapter: Adapter(Wrap(i32)) = Complete({} as Maker, &wrap, 3);
  Core.Print(Read(&adapter));
}
