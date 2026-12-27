// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Slices
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   11
//   -2
//
// A buffer's element layout depends on T. The owning class has a fixed
// pointer, size and tag, so its old lifetime ends at the assignment.

import Core library "io";

class Batch(T: Core.Copy & Core.Destroy) {
  var items: Core.Buf(T);
  var tag: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.tag); }
  }
}

fn Refill[T: Core.Copy & Core.Destroy](ref b: Batch(T), value: T) {
  b = {.items = Core.Buf(T).Make(2, value), .tag = b.tag + 1};
}

fn Run() -> i32 {
  var b: Batch(i32) = {.items = Core.Buf(i32).Make(1, 5), .tag = 1};
  Refill(ref b, 11 as i32);
  Core.Print(b.items[1]);
  return 0;
}
