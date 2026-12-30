// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "values";

import Core library "io";

class Unit(T: Core.Copy & Core.Destroy) { var n: T; }
class Label { var code: i32; }

impl Label as Core.EqWith(Unit(i32)) {
  fn Equal(self, other: Unit(i32)) -> bool {
    Core.Print(400 + other.n);
    return self.code == other.n;
  }
}

alias Plain = {.a: Label, .b: Label};
alias Units = {.a: Unit(i32), .b: Unit(i32)};

class Compare(T: Core.EqWith(Units)) {
  fn Same(x: T, y: Units) -> bool { return x == y; }
}

alias Labels = Compare(Plain);
