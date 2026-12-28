// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//
// A const view still denotes the original object. The same address as a
// template argument must select one specialization with a shared counter.

import Core library "io";
import Cpp;
import library "a";

inline Cpp '''c++
template <const int* P> inline int Next() { static int n = 0; return ++n; }
constexpr bool same = &Carbon::count == &Carbon::view;
inline int Same() { return same; }
inline int NextCount() { return Next<&Carbon::count>(); }
inline int NextView() { return Next<&Carbon::view>(); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Same());
  Core.Print(Cpp.NextCount());
  Core.Print(Cpp.NextView());
  return 0;
}
