// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: COMPILE-FAIL a struct literal is converted to a value before it matches a struct pattern, so its fields can't initialize a `var` without a copy or bind to a `ref`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//   3
//
// The elements of a tuple literal initialize the parts of a tuple pattern
// directly, and those of a struct literal have to do the same.

import Core library "io";

// Not copyable.
class Item { var n: i32; }

fn InTuple((var item: Item, n: i32)) -> i32 { return item.n * 10 + n; }
fn InStruct({.item = var item: Item, .n = n: i32}) -> i32 {
  return item.n * 10 + n;
}
fn Add({.to = ref to: i32, .n = n: i32}) { to += n; }

fn Run() {
  Core.Print(InTuple(({.n = 1} as Item, 2)));
  Core.Print(InStruct({.item = {.n = 1} as Item, .n = 2}));
  var sum: i32 = 1;
  Add({.to = ref sum, .n = 2});
  Core.Print(sum);
}
