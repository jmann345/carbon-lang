// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//   3
//   3
//
// Both libraries use the same type arguments. Each Worker belongs to
// its own library, including when the caller instantiates its method.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CallA(true));
  Core.Print(CallA(7));
  Core.Print(CallB(true));
  Core.Print(CallB(7));
}
