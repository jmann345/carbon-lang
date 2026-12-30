// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
#ifndef NUM_H
#define NUM_H
struct Num { int n; };
#endif
''';

class X { var v: i32; }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other; }
}
impl X as Core.AddWith(bool) where .Result = Core.Optional(Cpp.Num) {
  fn Op(unused self, unused other: bool) -> Core.Optional(Cpp.Num) {
    return Core.Optional(Cpp.Num).None();
  }
}
