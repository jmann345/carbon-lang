// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when an integer literal converts to a `Core.Optional(i32)`
// EXPECT-EXIT: 42
//
// An integer literal converts to `Core.Optional(i32)`, because a type converts
// to an Optional when it converts to the Optional's value type
// (docs/design/optional.md, "The type").

fn Find(known: bool) -> Core.Optional(i32) {
  if (known) { return 42; }
  return Core.Optional(i32).None();
}

fn Run() -> i32 { return Find(true).Get(); }
