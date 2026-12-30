// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
''';

class X { var v: i32; }
class P { var k: i32; }

// C++ only has a type for this result if a file includes `<carbon/expected.h>`.
impl X as Core.AddWith(P*) where .Result = Core.Result(Cpp.Num*, i32) {
  fn Op(self, unused other: P*) -> Core.Result(Cpp.Num*, i32) {
    return Core.Result(Cpp.Num*, i32).Failure(self.v + 100);
  }
}
impl X as Core.AddWith(Core.Optional(P*)) where .Result = i32 {
  fn Op(self, unused other: Core.Optional(P*)) -> i32 { return self.v + 200; }
}

inline Cpp '''c++
inline int AddHere(const Carbon::X* x, Carbon::P* p) { return *x + p; }
''';

fn AddHere(x: X*, p: P*) -> i32 { return Cpp.AddHere(x, p); }
