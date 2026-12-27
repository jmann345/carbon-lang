// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "leaf";

import Core library "io";
import library "types";

private class Tag(T: type) { var n: i32; var t: T; }

impl Cell(Tag(i32)) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.value.n); }
}
impl Cell(Tag(bool)) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(1100 + self.value.n); }
}
impl Cell(Cell(Tag(i32))) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(2100 + self.value.value.n); }
}

class Holder {
  var n: i32;
  fn A(self) -> Cell(Tag(i32)) {
    return {.value = {.n = self.n, .t = self.n}};
  }
  fn B(self) -> Cell(Tag(bool)) {
    return {.value = {.n = self.n, .t = true}};
  }
  fn C(self) -> Cell(Cell(Tag(i32))) {
    return {.value = {.value = {.n = self.n, .t = self.n}}};
  }
}
