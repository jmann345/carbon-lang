// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when a file without C++ calls a generic function of another library that reads a C++ global
// EXPECT-EXIT: 42

import library "extent";

fn Run() -> i32 { return Rows(i32); }
