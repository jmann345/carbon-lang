// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -5
//   11
//   1
//   7
//
// The C++ entry point can call a builtin or return a folded constant.
// Neither target has a native Carbon function to take the address of.

import Core library "io";
import Cpp;

fn Neg(n: i32) -> i32 = "int.snegate";
fn Sum(a: i32, b: i32) -> i32 = "int.sadd";
musteval fn Seven() -> i32 { return 7; }

inline Cpp '''c++
using Unary = int (*)(int);
using Binary = int (*)(int, int);
inline int Apply(Binary op) { return op(7, 4); }
inline int Same(Binary op) { return op == &Carbon::Sum; }
inline int Read(int (*op)()) { return op(); }
''';

fn Run() {
  let unused p: Cpp.Unary = Neg;
  Core.Print(Neg(5));
  let add: Cpp.Binary = Sum;
  Core.Print(Cpp.Apply(add));
  Core.Print(Cpp.Same(Sum));
  Core.Print(Cpp.Read(Seven));
}
