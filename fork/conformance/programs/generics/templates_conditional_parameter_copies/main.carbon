// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   1001
//   113
//   -111
//   1001
//   1002
//   323
//   -212
//   -111
//   0
//   3
//   12
//   -2
//   -1
//
// The same call in the selected arm makes zero, one or two parameter copies.
// Each copy lives through Print. Destroy both in reverse order and preserve
// the two originals across all calls. The template stays in this file.

import Core library "io";
import library "readers";

fn Select(template Reader: type, take: bool, a: Ticket, b: Ticket) {
  Core.Print(if take then Reader.Read(a, b) else 0);
}

fn Run() -> i32 {
  var a: Ticket = {.id = 1};
  var b: Ticket = {.id = 2};
  Select(BothBorrowed, true, a, b);
  Select(FirstCopied, true, a, b);
  Select(BothCopied, true, a, b);
  Select(BothCopied, false, a, b);
  Select(BothBorrowed, true, a, b);
  Core.Print(10 * a.id + b.id);
  return 0;
}
