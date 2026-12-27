// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   1
//   17
//
// A callback in a generic of another library must name the same function
// that this file sees, including when C++ takes its address directly.

import Core library "io";
import library "worker";
import Cpp inline '''c++
using Op = int (*)(int);
inline Op saved;
extern "C" int Apply(Op op) noexcept {
  saved = op;
  return op(16);
}
''';

inline Cpp '''c++
inline int Same(Op op) { return op == saved && op == &Carbon::Increment; }
''';

fn Run() {
  Core.Print(Invoke(true, true));
  Core.Print(Cpp.Same(Increment));
  Core.Print(Invoke(5 as i32, false));
}
