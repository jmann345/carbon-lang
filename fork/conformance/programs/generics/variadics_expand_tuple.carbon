// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// KNOWN-FAIL: COMPILE-FAIL `...expand` is not implemented
// EXPECT-EXIT: 42
//
// `...expand` passes the elements of a tuple value as separate arguments
// (docs/design/variadics.md, "Pack expansions").

fn Area(width: i32, height: i32) -> i32 { return width * height; }

fn Run() -> i32 {
  let size: (i32, i32) = (6, 7);
  return Area(...expand size);
}
