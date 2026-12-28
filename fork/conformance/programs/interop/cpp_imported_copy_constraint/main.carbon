// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL after diagnosing an indirect C++ import the compiler crashes importing a Core.Copy witness
// EXPECT-EXIT: 41

import library "box";

fn Run() -> i32 { return ReadBox(Wrap(41)); }
