// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// The generic class belongs to the API, and its argument to one implementation
// file. The two W have no `private`: their file already limits them.

import Core library "io";
import library "box";

fn Run() {
  Core.Print(CallFirst());
  Core.Print(CallSecond());
}
