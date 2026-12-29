// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL looking for the default destructor of a pointer repeats the lookup for its enclosing class
// EXPECT-EXIT: 42

class N { var next: N*; }

fn Run() -> i32 {
  N as Core.Destroy;
  return 42;
}
