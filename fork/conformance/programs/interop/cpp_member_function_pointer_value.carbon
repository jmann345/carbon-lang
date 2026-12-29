// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: RUN-FAIL a C++ member function pointer that Carbon gets and passes on has another value, and a call through it crashes
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13

import Core library "io";
import Cpp inline '''c++
struct S {
  int n = 1;
  int Add(int v) const { return n + v; }
};
using Member = int (S::*)(int) const;
inline Member GetMember() { return &S::Add; }
inline int Call(Member member) { return (S().*member)(12); }
''';

fn Run() -> i32 {
  let member: Cpp.Member = Cpp.GetMember();
  Core.Print(Cpp.Call(member));
  return 0;
}
