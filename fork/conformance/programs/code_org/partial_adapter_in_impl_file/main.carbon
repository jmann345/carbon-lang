// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//
// Only the impl file knows what `Adapter` adapts. A virtual function of the object
// calls a C++ function that the impl file doesn't have. The object was complete
// before it became `partial`.

import Core library "io";
import library "lib";

fn Run() {
  Core.Print(Go(3));
}
