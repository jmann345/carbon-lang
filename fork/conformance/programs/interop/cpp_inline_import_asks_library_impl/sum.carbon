// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "sum";

import Cpp inline '''c++
struct Item { int x; };
''';

class Sum {
  var n: i32;
  impl as Core.AddWith(Cpp.Item*) where .Result = i32 {
    fn Op(self: Self, unused other: Cpp.Item*) -> i32 { return self.n; }
  }
}
