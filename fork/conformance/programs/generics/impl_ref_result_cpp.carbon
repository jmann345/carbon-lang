// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   108
//   107
//   7
//   8

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Number {
  int n;
  Number(int n) : n(n) {}
  Number(const Number& other) : n(other.n + 100) {}
};
''';

interface Get { fn Read(ref self) -> Cpp.Number; }
class Holder(Tag: type) { var item: Cpp.Number*; }
impl forall [Tag: type] Holder(Tag) as Get {
  fn Read(ref self) -> ref Cpp.Number { return *self.item; }
}

fn Checked[T: Get](ref x: T) -> i32 {
  var result: Cpp.Number = x.(Get.Read)();
  return result.n;
}

fn Run() {
  var a: Cpp.Number = Cpp.Number.Number(7);
  var b: Cpp.Number = Cpp.Number.Number(8);
  var h: Holder(bool) = {.item = &a};
  var k: Holder(i32) = {.item = &b};
  Core.Print(Checked(ref h));
  Core.Print(Checked(ref k));
  var direct: Cpp.Number = h.(Get.Read)();
  Core.Print(direct.n);
  Core.Print(a.n);
  Core.Print(b.n);
}
