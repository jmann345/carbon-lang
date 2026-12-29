// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: OUTPUT-MISMATCH the checked function copies the field after Bump changes it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   408
//   8
//   1013
//   13
//   1418
//   18
//
// The first argument saves the old field. Only Bump changes the source.
// Each call mutates its own copy, including a repeat of the first specific.

import Core library "io";
import library "order";

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  Core.Print(First(ref t));
  Core.Print(t.n);
  Core.Print(Second(ref t));
  Core.Print(t.n);
  Core.Print(First(ref t));
  Core.Print(t.n);
  return 0;
}
