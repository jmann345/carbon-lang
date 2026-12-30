// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   101
//   2
//   102
//   1004
//   11
//   111
//   12
//   112
//   1008
//   8
//   203
//   223
//   -112
//   -12
//   -111
//   -11
//   -102
//   -2
//   -101
//   -1
//   0
//
// Each Sum sees every object made so far. Pair sees all eight and prints
// the two sums. Only then can the statement destroy the two groups, each
// in reverse element order, with the wrapper before its input.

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

fn Wrap(item: Item) -> Item { return Make(100 + item.n); }
fn Read(item: Item) -> i32 { return item.n; }

fn Sum(... each n: i32) -> i32 {
  Core.Print(1000 + live);
  var total: i32 = 0;
  ... total += each n;
  return total;
}

fn Pair(a: i32, b: i32) {
  Core.Print(live);
  Core.Print(a);
  Core.Print(b);
}

fn Report(... each n: i32) {
  Pair(Sum(... Read(Wrap(Make(each n)))),
       Sum(... Read(Wrap(Make(each n + 10)))));
  Core.Print(live);
}

fn Run() -> i32 {
  Report(1, 2);
  return 0;
}
