// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   11
//   12
//   12
//   21
//   30
//
// Two aliases refer to private variables with the same original spelling.
// The caller has its own private variable of that name. Each specialization
// must update the storage in the library that owns its argument.

import Core library "io";
import Cpp;
import library "b";
import library "a";

private var num: i32 = 30;

inline Cpp '''c++
template <int* P> [[gnu::noinline]] inline int Bump() { return ++*P; }

inline int BumpA() { return Bump<&Carbon::from_a>(); }
inline int BumpB() { return Bump<&Carbon::from_b>(); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.BumpB());
  Core.Print(Cpp.BumpA());
  Core.Print(Cpp.BumpA());
  Core.Print(ReadA());
  Core.Print(ReadB());
  Core.Print(num);
  return 0;
}
