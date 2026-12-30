// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   11
//   212
//   -11
//   -1
//   3
//   13
//   216
//   -13
//   -3
//   0
//   4
//   14
//   218
//   -14
//   -4
//   2
//   12
//   214
//   -12
//   -2
//   1
//   1
//   0
//   0
//
// Each test sees two live arguments. Destroy them in reverse order before
// evaluating the next element, including on the element that stops the
// reduction. No argument is made for the third element or the empty pack.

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

fn Check(a: Item, b: Item) -> bool {
  Core.Print(100 * live + a.n + b.n);
  return a.n < 3;
}

fn All(... each n: i32) -> bool {
  return ...and Check(Make(each n), Make(10 + each n));
}

fn Any(... each n: i32) -> bool {
  return ...or Check(Make(each n), Make(10 + each n));
}

fn Run() -> i32 {
  Core.Print(if All(1, 3, 2) then 1 else 0);
  Core.Print(if Any(4, 2, 5) then 1 else 0);
  Core.Print(if All() then 1 else 0);
  Core.Print(if Any() then 1 else 0);
  Core.Print(live);
  return 0;
}
