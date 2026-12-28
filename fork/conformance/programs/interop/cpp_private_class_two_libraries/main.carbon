// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   11
//   22
//
// Two libraries have a private class of the same name with other fields. They
// are two types in C++, too, so a template has an instance for each. C++ code in
// this file calls a method of each.

import Core library "io";
import Cpp;
import library "a";
import library "b";

inline Cpp '''c++
inline int CallA() { return Carbon::MakeA(1).Get(); }
inline int CallB() { return Carbon::MakeB(2).Get(); }
''';

fn Run() -> i32 {
  Core.Print(IdInA(1));
  Core.Print(IdInB(2));
  Core.Print(Cpp.CallA());
  Core.Print(Cpp.CallB());
  return 0;
}
