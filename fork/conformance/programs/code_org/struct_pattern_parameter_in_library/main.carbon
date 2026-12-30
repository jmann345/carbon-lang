// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `FATAL` when it imports a function that has a struct pattern as a parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//

import Core library "io";
import library "lib";

fn Run() { Core.Print(Second({.x = 1, .y = 2})); }
