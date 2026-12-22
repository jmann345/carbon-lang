// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: COMPILE-FAIL a string literal does not convert to `const char*`
// EXPECT-EXIT: 42
//
// A string literal is passed to a C++ `const char*` parameter: a literal gets a
// C++ type by the C++ rules when it is an argument of a C++ function
// (docs/design/interoperability/literals.md, "Overview").

import Cpp library "<cstdlib>";

fn Run() -> i32 { return Cpp.atoi("42"); }
