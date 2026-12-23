// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "second";

import library "cell";

// A class that isn't generic with a base that is.
base class Pair {
  extend base: Cell(Small);
  override fn Size(self) -> i32 { return 2 * self.base.count; }
}

fn SecondSmall() -> i32 {
  var cell: Cell(Small) = {.count = 4};
  return SizeOf(Small, &cell);
}

fn SecondPair() -> i32 {
  var pair: Pair = {.base = {.count = 5}};
  return SizeOf(Small, &pair);
}
