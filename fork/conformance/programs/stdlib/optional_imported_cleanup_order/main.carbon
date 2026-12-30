// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   102
//   7
//   -103
//   -203
//   -102
//   -202
//   -101
//   -201
//
// The copies create generations 2 and 3. Starting with the newest,
// each Token destroys itself and then its Leaf. The empty alternative
// destroys neither. All three generations use the library's Token.

import library "values";
import Core library "io";

fn Run() {
  var unused vacant: Nested = Nested.None();
  var t: Token = {.leaf = {.generation = 1}};
  var i: Item = Item.Some(t);
  var unused n: Nested = Nested.Some(i);
  Core.Print(7);
}
