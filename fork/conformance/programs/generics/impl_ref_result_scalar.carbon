// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   7

import Core library "io";

interface Get { fn Read(ref self) -> i32; }
class Holder { var n: i32; }
impl Holder as Get {
  fn Read(ref self) -> ref i32 { return self.n; }
}

fn Checked[T: Get](ref x: T) -> i32 { return x.(Get.Read)(); }

fn Run() {
  var h: Holder = {.n = 7};
  Core.Print(h.(Get.Read)());
  Core.Print(Checked(ref h) + 1);
  Core.Print(h.n);
}
