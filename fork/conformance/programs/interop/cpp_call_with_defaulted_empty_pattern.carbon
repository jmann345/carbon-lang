// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   8
//
// C++ has no parameter for `() = ()`, so the argument is that of `b`.

import Core library "io";
import Cpp;

fn Take(() = (), b: i32 = 8) -> i32 { return b; }

inline Cpp '''c++
inline int WithArgument() { return Carbon::Take(3); }
inline int WithoutArgument() { return Carbon::Take(); }
''';

fn Run() {
  Core.Print(Cpp.WithArgument());
  Core.Print(Cpp.WithoutArgument());
}
