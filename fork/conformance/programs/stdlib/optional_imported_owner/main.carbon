// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 42
//
// The library names Owner with the cleanup of Optional(i32) as part of
// the argument. The caller must use the name of that same function.

import library "values";

fn Run() -> i32 {
  var entry: Entry = {.value = Core.Optional(i32).Some(42)};
  return entry.value.Get();
}
