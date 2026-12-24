// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//   3
//   20
//   7
//   8
//   1
//
// A `const` view of a variable is the variable itself for C++, not a constant.
// The instances of a C++ template with its address are shared by the files, the
// optimizer reads it again after a write, and C++ can write the variable by its
// own name.

import Core library "io";
import Cpp;
import library "counter";

inline Cpp '''c++
// The sum of 2, 3, 4, 5 and 6.
__attribute__((noinline)) int Sum() {
  int sum = 0;
  for (int i = 0; i < 5; ++i) {
    sum += Carbon::view;
    Carbon::Increment();
  }
  return sum;
}
inline void Write(int value) { Carbon::num = value; }
constexpr bool same = &Carbon::view == &Carbon::num;
inline int IsSame() { return same; }
''';

fn Run() -> i32 {
  Core.Print(ReadView());
  Core.Print(CountInApiFile());
  Core.Print(CountInImplFile());
  Core.Print(CountInApiFile());
  Increment();
  Core.Print(Cpp.Sum());
  Core.Print(num);
  Cpp.Write(8);
  Core.Print(ReadView());
  Core.Print(Cpp.IsSame());
  return 0;
}
