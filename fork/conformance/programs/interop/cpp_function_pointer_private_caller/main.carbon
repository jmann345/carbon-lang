// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   110
//   11
//   11
//
// Only C++ takes the address of the local Step. The generic must pass
// the worker's Step, with a distinct address and behavior.

import Core library "io";
import library "worker";
import Cpp;

private fn Step(n: i32) -> i32 { return n + 100; }

inline Cpp '''c++
using Op = int (*)(int);
extern "C" int Apply(Op op) noexcept {
  return op == &Carbon::Step ? -1 : op(10);
}
inline int Local() { return Carbon::Step(10); }
''';

fn Run() {
  Core.Print(Cpp.Local());
  Core.Print(Invoke(true, true));
  Core.Print(Invoke(3 as i32, false));
}
