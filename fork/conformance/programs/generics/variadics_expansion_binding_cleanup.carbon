// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   203
//   -2
//   -1
//   0
//   3
//   4
//   207
//   2007
//   -4
//   -3
//   0
//
// The let binds an integer. Its initializer's objects still live through
// the following print, ending with the binding both on an early return
// and on fallthrough (docs/design/ownership.md, rule 3).

import Core library "io";

var live: i32 = 0;

class Item {
  var n: i32;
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

fn Read(item: Item) -> i32 { return item.n; }

fn Sum(... each n: i32) -> i32 {
  var total: i32 = 0;
  ... total += each n;
  return total;
}

fn Observe(early: bool, ... each n: i32) {
  let value: i32 = Sum(... Read(Make(each n)));
  Core.Print(100 * live + value);
  if (early) { return; }
  Core.Print(1000 * live + value);
}

fn Run() -> i32 {
  Observe(true, 1, 2);
  Core.Print(live);
  Observe(false, 3, 4);
  Core.Print(live);
  return 0;
}
