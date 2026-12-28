// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: COMPILE-FAIL the checker reports a missing return for an exhaustive match with an i32 literal in a choice payload
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   10
//   42

import Core library "io";

choice Opt {
  Some(n: i32),
  None
}

// The binding covers every Some value that the literal does not match.
fn F(o: Opt) -> i32 {
  match (o) {
    case .Some(0) => { return 10; }
    case .Some(n: i32) => { return n; }
    case .None => { return -1; }
  }
}

fn Run() {
  Core.Print(F(Opt.None));
  Core.Print(F(Opt.Some(0)));
  Core.Print(F(Opt.Some(42)));
}
