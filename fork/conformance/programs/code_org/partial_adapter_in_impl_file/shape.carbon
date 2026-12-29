// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import Cpp inline '''c++
inline int Twice(int n) { return n * 2; }
''';

base class Shape(T: Core.Destroy) {
  var n: i32;
  virtual fn Get(self) -> i32 { return Cpp.Twice(self.n); }
}

fn MakeShape(n: i32) -> Shape(i32) { return {.n = n}; }
fn ReadShape(p: Shape(i32)*) -> i32 { return p->Get(); }
