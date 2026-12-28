// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   107
//   7

import Core library "io";
import library "model";

fn Checked[T: Get](ref x: T) -> i32 {
  var result: Number = x.(Get.Read)();
  return result.n;
}

fn Run() {
  var h: Holder = {.item = {.n = 7}};
  Core.Print(h.(Get.Read)().n);
  Core.Print(Checked(ref h));
  Core.Print(h.item.n);
}
