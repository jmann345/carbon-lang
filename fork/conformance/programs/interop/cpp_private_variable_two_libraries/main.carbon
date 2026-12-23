// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//   1
//   2
//   10
//   20
//
// Two libraries have a private variable of the same name. C++ code in this file
// names the one of `a`, and Carbon code next to it uses both. A C++ template
// that has the address of a variable as an argument has an instance for each.

import Core library "io";
import Cpp;
import library "a";
import library "b";

inline Cpp '''c++
inline int ReadA() { return Carbon::num_a; }
inline void Write(int value) { Carbon::num_a = value; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.ReadA());
  Core.Print(num_a);
  Core.Print(num_b);
  Core.Print(ReadInA());
  Core.Print(ReadInB());
  Cpp.Write(10);
  num_b = 20;
  Core.Print(GetA());
  Core.Print(GetB());
  return 0;
}
