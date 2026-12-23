// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//   9
//   11
//   30
//
// A private variable and a private function of an API file are the same ones in
// the implementation file, and in this file, which reaches them through aliases.
// A private class of one implementation file is not the one of another.

import Core library "io";
import library "counter";
import library "other";

fn Run() -> i32 {
  Core.Print(visible_count);
  Skip();
  Core.Print(visible_count);
  Core.Print(Next());
  VisibleBump();
  Core.Print(visible_count);
  Core.Print(OtherSize());
  return 0;
}
