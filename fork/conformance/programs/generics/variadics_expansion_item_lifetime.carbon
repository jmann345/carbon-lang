// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   102
//   11
//   12
//   -2
//   -1
//   0
//   3
//   4
//   102
//   13
//   14
//   -4
//   -3
//   0
//   100
//   0
//   5
//   101
//   15
//   -5
//   0
//
// Each call to Take prints 100 plus the live count, then 10 plus each
// argument. Its value parameters borrow the objects made by the expansion.
// Two calls use the same arity with different objects. Take still runs
// once for the empty expansion.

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

fn Take(... each item: Item) {
  Core.Print(100 + live);
  ... Core.Print(10 + each item.n);
}

fn Report(... each n: i32) {
  Take(... Make(each n));
  Core.Print(live);
}

fn Run() -> i32 {
  Report(1, 2);
  Report(3, 4);
  Report();
  Report(5);
  return 0;
}
