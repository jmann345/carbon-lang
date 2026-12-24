// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on the impl file of a library whose API file has an `impl` that names a C++ function pointer type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4

import library "callbacks";

fn Run() { PrintId(); }
