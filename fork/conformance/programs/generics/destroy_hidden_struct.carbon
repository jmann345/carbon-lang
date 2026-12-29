// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL a destructor for an unrelated struct with the same layout prevents trivial destruction of the class
// EXPECT-EXIT: 42
// EXPECT-STDOUT:
//   -42

import Core library "io";

class Item { var value: i32; }
class Holder { var item: Item; }

impl {.item: Item} as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-self.item.value); }
}

fn Run() -> i32 {
  Holder as Core.TrivialDestroy;
  var actual: {.item: Item} = {.item = {.value = 42}};
  return actual.item.value;
}
