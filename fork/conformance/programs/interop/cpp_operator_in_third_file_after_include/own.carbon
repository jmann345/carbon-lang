// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import Core library "io";
import library "x";
import Cpp;

class Own { var n: i32; }

// C++ has the operator without `const` if it can call both.
impl X as Core.AddWith(const Own) where .Result = i32 {
  fn Op(unused self, unused other: const Own) -> i32 {
    Core.Print(100);
    return 0;
  }
}
// C++ only has a type for this result after `#include <string_view>`.
impl X as Core.AddWith(Own) where .Result = str {
  fn Op(unused self, unused other: Own) -> str {
    Core.Print(200);
    return "";
  }
}

inline Cpp '''c++
inline void BeforeInOwn(const Carbon::X& x, const Carbon::Own& own) { x + own; }
''';

inline Cpp '''c++
#include <string_view>
inline void AfterInOwn(const Carbon::X& x, const Carbon::Own& own) { x + own; }
''';

fn AddInOwn(x: X, own: Own) {
  Cpp.BeforeInOwn(x, own);
  Cpp.AfterInOwn(x, own);
}
