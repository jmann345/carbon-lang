// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   3
//   2
//   12
//   1
//
// A class extends an abstract class of another library, and its objects are
// destroyed as in one file.

import library "shapes";

import Core library "io";

class Square {
  extend base: Named;
  var side: Item;
  override fn Area(self) -> i32 { return 7 * self.side.id; }
}

fn Run() -> i32 {
  var square: Square = {.base = {.base = {.item = {.id = 1}},
                                 .name = {.id = 2}},
                        .side = {.id = 3}};
  Core.Print(Twice(&square));
  return 0;
}
