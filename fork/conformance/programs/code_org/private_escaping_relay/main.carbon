// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//
// Get returns a private type through another library. The caller must
// refer to the same method that the defining library emits.

import Core library "io";
import library "relay";

fn Run() {
  Core.Print(Get().Calc(7, 4));
}
