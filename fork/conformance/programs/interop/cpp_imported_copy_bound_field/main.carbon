// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the importer stops at a CHECK after diagnosing the indirect C++ import of a field with a Copy constraint
// EXPECT-EXIT: 42
//
// The returned type is an ordinary Carbon class. Its field carries the
// Copy witness for Point. Only the client reads the nested field.

import library "points";

fn Run() -> i32 { return Wrap(42).item.value.n; }
