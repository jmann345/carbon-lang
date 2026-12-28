// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   1009
//   108
//   1010
//   7
//   10

import Core library "io";

class Pair {
  var a: i32;
  var b: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.a = self.a + 100, .b = self.b + 1000}; }
  }
}

interface Get { fn Read(ref self) -> Pair; }
class Holder(Tag: type) { var item: Pair; }
impl forall [Tag: type] Holder(Tag) as Get {
  fn Read(ref self) -> ref Pair { return self.item; }
}

fn Checked[T: Get](ref x: T) {
  var result: Pair = x.(Get.Read)();
  Core.Print(result.a);
  Core.Print(result.b);
}

fn Run() {
  var h: Holder(bool) = {.item = {.a = 7, .b = 9}};
  var k: Holder(i32) = {.item = {.a = 8, .b = 10}};
  Checked(ref h);
  Checked(ref k);
  Core.Print(h.item.a);
  Core.Print(k.item.b);
}
