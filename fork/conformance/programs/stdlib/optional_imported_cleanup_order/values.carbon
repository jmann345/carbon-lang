// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "values";

import Core library "io";

class Leaf {
  var generation: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-200 - self.generation); }
  }
}

class Token {
  var leaf: Leaf;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.leaf.generation);
      return {.leaf = {.generation = self.leaf.generation + 1}};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-100 - self.leaf.generation); }
  }
}

alias Item = Core.Optional(Token);
alias Nested = Core.Optional(Item);
