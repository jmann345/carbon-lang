// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   9
//
// Neither an ordinary integer copy nor its cleanup can change the
// boolean field, so these two returning arms cover the reference.

import Core library "io";

fn Read(flag: bool) -> i32 {
  var pair: (i32, bool) = (8, flag);
  match (pair) {
    case (var x: i32, true) => { return x; }
    case (var y: i32, false) => { return y + 1; }
  }
}

fn Run() {
  Core.Print(Read(true));
  Core.Print(Read(false));
}
