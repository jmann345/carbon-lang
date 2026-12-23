// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a literal that leaves out a field with a default value if another field is not constant
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   -1
//
// A field that a literal leaves out has its default value (docs/design/classes.md,
// "Defaults"), also if a function returns another field.

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn MakeItem(id: i32) -> Item { return {.id = id}; }

class Product {
  var item: Item;
  var count: i32 = 5;
}

fn Count(product: Product) -> i32 { return product.count; }

fn Run() -> i32 {
  Core.Print(Count({.item = MakeItem(1)}));
  return 0;
}
