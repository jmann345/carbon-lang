// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "record";

import Core library "io";

class Entry(T: type) { var n: i32; }

impl Entry(i32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.n); }
}
impl Entry(bool) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.n); }
}

fn Reset[T: type](ref e: Entry(T), n: i32) { e = {.n = n}; }
