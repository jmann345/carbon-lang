// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "first";

import library "cell";

fn FirstSmall() -> i32 {
  var cell: Cell(Small) = {.count = 2};
  return SizeOf(Small, &cell);
}

fn FirstLarge() -> i32 { return SizeOfNew(Large, 3); }

fn MakeSmall(count: i32) -> Cell(Small) { return {.count = count}; }
