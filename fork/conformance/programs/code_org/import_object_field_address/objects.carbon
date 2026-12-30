// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "objects";

class Item {
  var first: i32;
  var pair: (i32, i32);
  var part: {.n: i32};
}

var item: Item = {.first = 3, .pair = (5, 7), .part = {.n = 11}};
alias First = &item.first;
alias SecondOfPair = &item.pair.1;
alias Number = &item.part.n;

fn Total() -> i32 {
  return item.first + item.pair.0 + item.pair.1 + item.part.n;
}
