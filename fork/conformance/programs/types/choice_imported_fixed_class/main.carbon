// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   37
//   -27
//   -24
//   -17
//   -14
//   -12
//   -7
//   -4
//   -2
//
// The imported constructor copies the fixed key in both specifics. Only
// the second also owns the item. Each copy adds 10 to the token's ID.

import Core library "io";
import library "slots";

fn Show(s: Slot(i32)) {
  match (s) {
    case .Empty => { Core.Print(0); }
    case .Full(k: Token, v: i32) => {
      Core.Print(k.id);
      Core.Print(v);
    }
  }
}

fn Run() {
  var p: Token = {.id = 2};
  var q: Token = {.id = 4};
  var t: Token = {.id = 7};
  var a: Slot(i32) = Wrap(p, 37 as i32);
  var b: Slot(Token) = Wrap(q, t);
  var unused c: Slot(Token) = b;
  Show(a);
}
