// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tokens";

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Make(id: i32) -> Token {
  Core.Print(id);
  return (id + 0) as Token;
}

fn Show(t: Token) { Core.Print(100 + (t as i32)); }

fn InLibrary(test: bool) {
  Show(if test then Make(1) else Make(2));
  Core.Print(90);
}
