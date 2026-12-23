// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   300
//   4
//   10
//   6
//   700
//   16
//   9
//   1000
//
// Three files use `Cell(Small)`, two use `Cell(Large)`, and none of them is the
// library that defines `Cell`. Each has the vtables that it uses, and the
// program has one of each.

import Core library "io";
import library "cell";
import library "first";
import library "second";

fn PrintSmall(cell: Cell(Small)*) {
  Core.Print(cell->Size());
}

fn Run() {
  Core.Print(FirstSmall());
  Core.Print(FirstLarge());
  Core.Print(SecondSmall());
  Core.Print(SecondPair());

  var small: Cell(Small) = MakeSmall(6);
  PrintSmall(&small);
  Core.Print(SizeOfNew(Large, 7));
  var pair: Pair = {.base = {.count = 8}};
  PrintSmall(&pair);
  var other: Cell(Small) = {.count = 9};
  PrintSmall(&other);
  var large: Cell(Large) = {.count = 10};
  Core.Print(SizeOf(Large, &large));
}
