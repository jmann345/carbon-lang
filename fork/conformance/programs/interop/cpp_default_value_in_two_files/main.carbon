// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: LINK-FAIL each file in which C++ sees a Carbon function with a default value defines the variable for this value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//
// C++ code in two files leaves out the same argument.

import Core library "io";
import library "lib";
import library "first";
import Cpp;

inline Cpp '''c++
inline int Second() { return Carbon::AddOne(); }
''';

fn Run() {
  Core.Print(CallFirst());
  Core.Print(Cpp.Second());
}
