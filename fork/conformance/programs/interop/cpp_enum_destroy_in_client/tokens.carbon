// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tokens";

import Core library "io";
import Cpp inline '''c++
enum class Signal : int { Ready = 7 };
''';

alias Token = Cpp.Signal;
alias Sample = Cpp.Signal.Ready;

impl Token as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self as i32); }
}

fn InLibrary() {
  var unused token: Token = Sample;
}
