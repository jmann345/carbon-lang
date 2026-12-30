// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   3
//   -103
//   -102
//   -101
//   0
//
// The callee mutates the original objects through their addresses.
// Destroying a saved copy or reusing the last element's storage would
// print the wrong numbers.

import Core library "io";

var live: i32 = 0;

class Item {
  var n: i32;
  fn Address(ref self) -> Item* { return &self; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.n);
      live -= 1;
    }
  }
}

fn Make(n: i32) -> Item {
  Core.Print(n);
  live += 1;
  return {.n = n};
}

fn Bump(item: Item*) { item->n += 100; }

fn Touch(... each item: Item*) {
  Core.Print(live);
  ... Bump(each item);
}

fn Report(... each n: i32) {
  Touch(... Make(each n).Address());
  Core.Print(live);
}

fn Run() -> i32 {
  Report(1, 2, 3);
  return 0;
}
