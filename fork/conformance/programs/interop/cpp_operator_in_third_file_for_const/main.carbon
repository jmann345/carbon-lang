// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   7
//
// C++ can call only one of two operators for the same C++ types. They are in the
// file of the class of the other operand.

import Core library "io";
import library "x";
import library "own";
import Cpp;

inline Cpp '''c++
inline int Add(const Carbon::X& x, const Carbon::Own& own) { return x + own; }
inline int Subtract(const Carbon::X& x, const Carbon::Own& own) {
  return x - own;
}
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  let own: Own = {.n = 3};
  Core.Print(Cpp.Add(x, own));
  Core.Print(Cpp.Subtract(x, own));
  return 0;
}
