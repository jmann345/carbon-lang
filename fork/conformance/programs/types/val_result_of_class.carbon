// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a function returns a class with `-> val`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A function with `-> val` returns a value and no new object. The interface for
// indexing has such a function (docs/design/expressions/indexing.md,
// "IndexWith").

import Core library "io";

class Item {
  var id: i32;
  var weight: i64;
}

fn First(items: array(Item, 2)*) -> val Item { return (*items)[0]; }

fn Run() -> i32 {
  var items: array(Item, 2) = ({.id = 5, .weight = 1}, {.id = 6, .weight = 2});
  Core.Print(First(&items).id);
  return 0;
}
