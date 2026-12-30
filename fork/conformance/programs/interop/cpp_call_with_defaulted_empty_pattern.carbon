// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL a call from C++ gives the argument for the next parameter to a pattern without elements that has a default value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   8
//
// C++ has no parameter for `() = ()`. The pattern gets its default value, as it
// does in a function that also has a compile-time parameter.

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
