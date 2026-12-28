// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a `bool` inside a payload or a tuple does not count toward `match` exhaustiveness
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//
// `true` and `false` cover a `bool`, also inside a choice payload or a tuple,
// so these matches are exhaustive without a `default`
// (docs/design/pattern_matching.md).

import Core library "io";

choice Flag { Set(on: bool), Unset }

fn Of(f: Flag) -> i32 {
  match (f) {
    case .Set(true) => { return 1; }
    case .Set(false) => { return 2; }
    case .Unset => { return 3; }
  }
  return -1;
}

fn Pair(p: (u8, bool)) -> i32 {
  match (p) {
    case (_: u8, true) => { return 4; }
    case (_: u8, false) => { return 5; }
  }
  return -1;
}

fn Run() -> i32 {
  Core.Print(Of(Flag.Set(true)));
  Core.Print(Of(Flag.Set(false)));
  Core.Print(Of(Flag.Unset));
  Core.Print(Pair((1, true)));
  return 0;
}
