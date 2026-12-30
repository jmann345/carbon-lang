// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   427
//   427
//
// C++ code in two files leaves out the same arguments.

import Core library "io";
import library "lib";
import library "first";
import Cpp;

inline Cpp '''c++
inline int Second() { return Carbon::AddOne() * 10 + Carbon::Generic(1); }
''';

fn Run() {
  Core.Print(CallFirst());
  Core.Print(Cpp.Second());
}
