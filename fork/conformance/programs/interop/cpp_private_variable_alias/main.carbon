// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//
// An alias in another file names the same private variable. So a C++ template
// that has its address as an argument has one instance, with one counter.

import Core library "io";
import Cpp;
import library "a";

inline Cpp '''c++
#ifndef NEXT_H_
#define NEXT_H_
template <int* P> [[gnu::noinline]] inline int Next() {
  static int count = 0;
  return ++count;
}
#endif
inline int NextInMain() { return Next<&Carbon::num_a>(); }
''';

fn Run() -> i32 {
  Core.Print(NextInA());
  Core.Print(Cpp.NextInMain());
  Core.Print(NextInA());
  return 0;
}
