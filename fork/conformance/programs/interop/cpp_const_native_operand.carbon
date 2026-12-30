// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 42
//
// No C++ code uses the tuple or its str field. In particular, the
// Carbon operator does not require a C++ string_view declaration.

import Cpp inline '''c++
struct Step { int n; };
inline Step Make() { return {2}; }
''';

class Start { var n: i32; }

impl (Start, str) as Core.AddWith(const Cpp.Step) where .Result = i32 {
  fn Op(self, step: const Cpp.Step) -> i32 {
    let n: i32 = step.n;
    return self.0.n + (self.1.Size() as i32) + n;
  }
}

fn Read(p: const Cpp.Step*) -> i32 {
  let pair: (Start, str) = ({.n = 37}, "abc");
  return pair + *p;
}

fn Run() -> i32 {
  var step: Cpp.Step = Cpp.Make();
  return Read(&step);
}
