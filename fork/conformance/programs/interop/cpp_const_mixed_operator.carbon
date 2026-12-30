// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
//
// For a value on the left, the exported member binds both operands as
// is and Carbon finds its impl. For a mutable variable, the C++ overload
// binds the left operand better (F-035). The right operand stays const.

import Cpp inline '''c++
struct Step { int n; };
inline Step Make() { return {2}; }
''';

class Total { var n: i32; }

impl Total as Core.AddWith(const Cpp.Step) where .Result = i32 {
  fn Op(self, step: const Cpp.Step) -> i32 {
    let n: i32 = step.n;
    return self.n + n;
  }
}

inline Cpp '''c++
inline int operator+(Carbon::Total& x, const Step& step) {
  return x.n - step.n;
}
''';

fn Read(p: const Cpp.Step*) -> i32 {
  let a: Total = {.n = 40};
  var b: Total = {.n = 40};
  if ((a + *p) != 42) { return 1; }
  if ((b + *p) != 38) { return 2; }
  return 0;
}

fn Run() -> i32 {
  var step: Cpp.Step = Cpp.Make();
  return Read(&step);
}
