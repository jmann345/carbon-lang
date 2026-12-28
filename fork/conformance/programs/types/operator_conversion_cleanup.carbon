// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   29
//   34
//   51
//   -29
//   -17
//   0
//
// Each conversion creates a fresh object. The inner addition uses 29
// first, but 17 was initialized first. Both die at the semicolon.

import Core library "io";

class Tracked {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

impl i32 as Core.As(Tracked) {
  fn Convert(self) -> Tracked {
    Core.Print(self);
    return {.id = self};
  }
}

impl Tracked as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 {
    let sum: i32 = self.id + other;
    Core.Print(sum);
    return sum;
  }
}

fn Run() -> i32 {
  let left: i32 = 17;
  let right: i32 = 29;
  let offset: i32 = 5;
  (left as Tracked) + ((right as Tracked) + offset);
  Core.Print(0);
  return 0;
}
