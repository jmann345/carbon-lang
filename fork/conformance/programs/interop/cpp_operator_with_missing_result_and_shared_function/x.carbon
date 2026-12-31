// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Core library "io";
import Cpp library "<ctime>";
import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum(int n) { return Num{n}; }
''';

class X {}

// C++ has one type for the operands of the first three.
impl X as Core.AddWith(Cpp.tm*) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.tm*) -> i32 {
    Core.Print(100);
    return 0;
  }
}
impl X as Core.AddWith(Core.Optional(Cpp.tm*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(Cpp.tm*)) -> i32 {
    Core.Print(200);
    return 0;
  }
}
impl X as Core.AddWith(const (Cpp.tm*)) where .Result = Cpp.Num {
  fn Op(unused self, unused other: const (Cpp.tm*)) -> Cpp.Num {
    Core.Print(300);
    return Cpp.MakeNum(0);
  }
}
impl X as Core.AddWith(Core.Optional(const Cpp.tm*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(const Cpp.tm*)) -> i32 {
    Core.Print(900);
    return 0;
  }
}
