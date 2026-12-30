// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21108
//   -11
//   10808
//   20822
//   -22
//   31323
//   -23
//   -13
//   1
//   20822
//   -22
//   10808
//   21108
//   -11
//   10808
//   10808
//   0
//   1
//   -8
//
// Each line from Check gives the live count, then the two two-digit IDs.
// The first call makes the left object, neither, the right, then both and
// skips the last element. The second call uses the same specific and never
// stops early. Only the right producer is delayed until instantiation.

import Core library "io";

var live: i32 = 0;

class Item {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.id);
      live -= 1;
    }
  }
}

fn Make(n: i32) -> Item {
  live += 1;
  return {.id = n};
}
class Maker {
  fn Make(n: i32) -> Item { return package.Make(n); }
}

fn Check(k: i32, left: Item, right: Item) -> bool {
  Core.Print(10000 * live + 100 * left.id + right.id);
  return k == 3;
}

fn Any[template T: type](unused maker: T, named: Item, ... each k: i32)
    -> bool {
  return ...or Check(
      each k, if (each k % 2) == 0 then named else Make(10 + each k),
      if each k < 2 then named else T.Make(20 + each k));
}

fn Run() -> i32 {
  let maker: Maker = {};
  var named: Item = Make(8);
  Core.Print(if Any(maker, named, 1, 0, 2, 3, 4) then 1 else 0);
  Core.Print(if Any(maker, named, 2, 0, 1, 0, 0) then 1 else 0);
  Core.Print(live);
  return 0;
}
