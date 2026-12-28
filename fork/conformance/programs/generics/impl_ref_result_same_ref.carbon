// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   9

import Core library "io";

interface Get { fn Read(ref self) -> ref i32; }
class Holder { var n: i32; }
impl Holder as Get {
  fn Read(ref self) -> ref i32 { return self.n; }
}

fn Set[T: Get](ref x: T, n: i32) {
  let p: i32* = &x.(Get.Read)();
  *p = n;
}

fn Run() {
  var h: Holder = {.n = 7};
  let p: i32* = &h.(Get.Read)();
  *p = 8;
  Core.Print(h.n);
  Set(ref h, 9);
  Core.Print(h.n);
}
