// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
struct Num { int n; };
''';

class X { var v: i32; }
impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v + other.v; }
}

class Other { var v: i32; }
impl Other as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(self, n: Cpp.Num) -> i32 { return self.v + n.n; }
}
