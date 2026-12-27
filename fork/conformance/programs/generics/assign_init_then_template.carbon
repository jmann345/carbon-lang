// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   5
//   2
//
// The same object is newly initialized in a checked generic, replaced
// through a live ref in a template, then explicitly destroyed.

import Core library "io";

var drops: i32 = 0;

class Token(T: type) {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { ++drops; }
  }
}

fn Init[T: type](ref slot: Core.MaybeUnformed(Token(T)), n: i32) {
  slot unsafe as Token(T) = {.n = n};
}

fn Replace[template T: type](ref dst: T, n: i32) { dst = {.n = n}; }

fn Run() -> i32 {
  var slot: Core.MaybeUnformed(Token(i32));
  Init(ref slot, 4);
  Core.Print(drops);
  Replace(ref (slot unsafe as Token(i32)), 5);
  Core.Print(drops);
  Core.Print((slot unsafe as Token(i32)).n);
  Core.SelfDestruct(ref (slot unsafe as Token(i32)));
  Core.Print(drops);
  return 0;
}
