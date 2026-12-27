// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   202
//   34
//   204
//   103
//
// The caller instantiates the same library assignment twice. The old
// objects need different destructors despite their identical layouts.

import Core library "io";
import library "record";

alias Left = Entry(i32);
alias Right = Entry(bool);

fn Run() -> i32 {
  var a: Left = {.n = 1};
  var b: Right = {.n = 2};
  Reset(ref a, 3);
  Reset(ref b, 4);
  Core.Print(a.n * 10 + b.n);
  return 0;
}
