// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   10
//   20
//
// Two libraries have a private interface and a private constraint of the same
// names, which are two concepts each in C++. So a C++ template that one of them
// constrains is not the template that the other one constrains.

import Core library "io";
import library "a";
import library "b";

fn Run() -> i32 {
  Core.Print(ScoreInA());
  Core.Print(ScoreInB());
  Core.Print(RankInA());
  Core.Print(RankInB());
  return 0;
}
