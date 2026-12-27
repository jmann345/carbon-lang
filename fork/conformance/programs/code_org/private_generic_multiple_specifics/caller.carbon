// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "caller";

import Core library "io";
import library "types";
import library "wrapper";

private class Tag(T: type) { var n: i32; var t: T; }

impl Cell(Tag(i32)) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.value.n); }
}
impl Cell(Tag(bool)) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(1200 + self.value.n); }
}
impl Cell(Cell(Tag(i32))) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(2200 + self.value.value.n); }
}

fn Check() {
  var w: Wrapper = Make(5);
  var unused hidden_a: typeof(w.holder.A()) = w.holder.A();
  var unused hidden_b: typeof(w.holder.B()) = w.holder.B();
  var unused hidden_c: typeof(w.holder.C()) = w.holder.C();
  var unused own_a: Cell(Tag(i32)) = {.value = {.n = 7, .t = 7}};
  var unused own_b: Cell(Tag(bool)) = {.value = {.n = 7, .t = true}};
  var unused own_c: Cell(Cell(Tag(i32))) =
      {.value = {.value = {.n = 7, .t = 7}}};
}
