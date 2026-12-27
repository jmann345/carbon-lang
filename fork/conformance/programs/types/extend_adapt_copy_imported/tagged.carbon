// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tagged";

class Payload {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 1}; }
  }
}

class Tagged(T: type) {
  extend adapt Payload;
}

fn MakePayload(n: i32) -> Payload { return {.n = n}; }

impl Tagged(i32) as Core.Copy {
  fn Op(self) -> Self {
    return MakePayload((self as Payload).n + 100) as Self;
  }
}
