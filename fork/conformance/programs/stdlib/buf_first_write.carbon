// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Slices
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   0
//   77
//
// Make initializes three fresh elements. The named source stays live.
// Count before scope exit to isolate these writes from buffer teardown.

import Core library "io";

var copies: i32 = 0;
var drops: i32 = 0;

class Item {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      ++copies;
      return {.n = self.n};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { ++drops; }
  }
}

fn Run() -> i32 {
  var source: Item = {.n = 7};
  var b: Core.Buf(Item) = Core.Buf(Item).Make(3, source);
  Core.Print(copies);
  Core.Print(drops);
  Core.Print(b[0].n * 10 + b[2].n);
  return 0;
}
