// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   11
//   12
//   9
//   104
//   -9
//   -12
//   -11
//   -1
//   33
//   1
//   21
//   22
//   9
//   104
//   -9
//   -22
//   -21
//   -1
//   53
//   0
//
// The two specifics have the same arity. The offset changes the expanded
// arguments. The fixed arguments are made on either side of the expansion
// and all four objects live through Sum. The return statement destroys
// them before the caller prints the result.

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

fn Sum(first: Item, ... each mid: Item, last: Item) -> i32 {
  Core.Print(100 + live);
  var total: i32 = first.n + last.n;
  ... total += each mid.n;
  return total;
}

fn Report(generic offset: i32, ... each n: i32) -> i32 {
  return Sum(Make(1), ... Make(each n + offset), Make(9));
}

fn Run() -> i32 {
  Core.Print(Report(10, 1, 2));
  Core.Print(Report(20, 1, 2));
  Core.Print(live);
  return 0;
}
