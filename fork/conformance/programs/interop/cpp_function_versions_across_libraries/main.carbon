// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: LINK-FAIL Clang emits the versions of a C++ function in each file that uses a generic function which calls it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   41
//
// `Add40` is defined in one file, so the program has one definition of each of
// its versions. The generic function that calls it is used in the other file.

import Core library "io";
import Cpp;
import library "library";

fn Run() { Core.Print(Call(true)); }
