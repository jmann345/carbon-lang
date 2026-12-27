// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: LINK-FAIL with optimization the C++ inline variable used by a generic function of another library is undefined
// EXPECT-EXIT: 42
//
// The library defines `rows` and reads it in `Rows`. The call links
// with `--optimize=none`.

import Cpp;
import library "extent";

fn Run() -> i32 { return Rows(i32); }
