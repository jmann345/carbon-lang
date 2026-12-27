// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   84
//   62
//
// Each imported generic calls both members of its library's private Pick.
// The i32 member contributes the tens digit and the bool member the units.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CallB(5));
  Core.Print(CallA(5));
}
