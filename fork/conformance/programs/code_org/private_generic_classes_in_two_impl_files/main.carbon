// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: OUTPUT-MISMATCH the functions of private generic classes with one name in two impl files of a library have one symbol, and the linker keeps one of them for both
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   105
//   205
//
// A name that an impl file declares is private to this file, and doesn't conflict
// with one of another file (docs/design/README.md, "Name visibility").

import Core library "io";
import library "lib";

fn Run() {
  let c: C = {.n = 5};
  Core.Print(First(c));
  Core.Print(Second(c));
}
