// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Slices
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   0
//   15
//   15
//   2
//   1
//   15
//   25
//
// Fill two fresh, padded elements by copying. A later indexed write to
// the second element must still call the assignment operator.

import Core library "io";

var copies: i32 = 0;
var assignments: i32 = 0;

class Item {
  var weight: i64;
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      ++copies;
      return {.weight = self.weight, .id = self.id + 10};
    }
  }
  impl as Core.AssignWith(Self) {
    fn Op(ref self, src: Self) {
      ++assignments;
      self.id = src.id + 20;
    }
  }
}

fn Run() -> i32 {
  var src: Item = {.weight = 7, .id = 5};
  var buf: Core.Buf(Item) = Core.Buf(Item).Make(2, src);
  Core.Print(copies);
  Core.Print(assignments);
  Core.Print(buf[0].id);
  Core.Print(buf[1].id);
  buf[1] = src;
  Core.Print(copies);
  Core.Print(assignments);
  Core.Print(buf[0].id);
  Core.Print(buf[1].id);
  return 0;
}
