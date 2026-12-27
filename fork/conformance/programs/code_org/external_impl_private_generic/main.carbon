// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// Each library specializes its own private Worker for bool. The out-of-line
// impls of the shared interface must still call different methods.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CallA(true));
  Core.Print(CallB(true));
}
