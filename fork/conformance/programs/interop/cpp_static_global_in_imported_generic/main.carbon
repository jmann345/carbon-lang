// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL a generic function of a library reads the caller’s C++ static variable of the same name
// EXPECT-EXIT: 42
//
// Each file has its own `rows`. The function in the library names its
// variable, which holds 42. The one declared here holds 19.

import Cpp inline '''c++
static int rows = 19;
''';
import library "extent";

fn Run() -> i32 { return Rows(i32); }
