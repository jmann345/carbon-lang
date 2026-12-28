// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -5
//
// A builtin converts to a C++ function pointer that nothing uses, in a constant
// and in a generic function that is never called.

import Core library "io";
import Cpp inline '''c++
using Fp = int (*)(int);
inline int Apply(Fp f, int x) { return f(x); }
''';

fn Neg(x: i32) -> i32 = "int.snegate";

fn Use[T: type](unused t: T, x: i32) -> i32 { return Cpp.Apply(Neg, x); }

fn Run() -> i32 {
  let unused p: Cpp.Fp = Neg;
  Core.Print(Neg(5));
  return 0;
}
