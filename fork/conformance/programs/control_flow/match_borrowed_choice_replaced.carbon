// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   20
//
// Design probe. The proposed rule treats a changed tag as a mismatch.
// Both writes leave a true key in the same layout. Only the first write
// leaves a Pair whose key the first arm can test.

import Core library "io";

choice Token { Start, End }
choice Box { Pair(t: Token, key: bool), Other(t: Token, key: bool) }

var source: Box = Box.Pair(Token.Start, false);
var change_tag: bool = false;

impl Token as Core.ImplicitAs(i32) {
  fn Convert(unused self) -> i32 {
    if (change_tag) {
      source = Box.Other(Token.End, true);
    } else {
      if (let .Pair(_: Token, ref key: bool) = source) {
        key = true;
      }
    }
    return 7;
  }
}

fn Read(ref box: Box) -> i32 {
  match (box) {
    case .Pair(n: i32, true) => { return n; }
    case .Other(_: Token, _: bool) => { return 20; }
    default => { return 30; }
  }
}

fn Run() {
  Core.Print(Read(ref source));
  source = Box.Pair(Token.Start, false);
  change_tag = true;
  Core.Print(Read(ref source));
}
