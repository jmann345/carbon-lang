// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "model";

class Number {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 100}; }
  }
}

interface Get { fn Read(ref self) -> Number; }
class Holder { var item: Number; }
impl Holder as Get {
  fn Read(ref self) -> ref Number { return self.item; }
}
