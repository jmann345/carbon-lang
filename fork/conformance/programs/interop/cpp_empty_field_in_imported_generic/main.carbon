// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL naming Gen triggers a diagnostic and a CHECK failure because only the library declares the C++ type of its field
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//
// Only the library imports C++. Initialize the empty field of Gen(i32)
// with {}, then replace it with a value returned by the library.
// Use adds the tag's 7 to the stored 3.

import Core library "io";
import library "lib";
fn Run() { var g: Gen(i32) = {.t = {}, .v = 3}; g.t = MakeTag(); Core.Print(Use(g.t, g.v)); }
