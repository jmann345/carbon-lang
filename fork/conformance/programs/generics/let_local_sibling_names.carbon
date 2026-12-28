// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// Same spelling in disjoint blocks, with one generic callee used by both.

fn Read(generic N: i32) -> i32 { return N; }

fn Choose(left: bool) -> i32 {
  if (left) {
    let generic W: i32 = 4;
    return Read(W);
  } else {
    let generic W: i32 = 2;
    return Read(W);
  }
}

fn Run() -> i32 { return Choose(true) * 10 + Choose(false); }
