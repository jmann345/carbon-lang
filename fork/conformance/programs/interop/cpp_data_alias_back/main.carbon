// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: LINK-FAIL the imported alias refers to a Carbon symbol instead of the original C++ variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//
// The Carbon alias names C++ storage in another library. A C++ use of
// the alias must access that same object.

import Core library "io";
import library "source";
import Cpp;

inline Cpp '''c++
inline int Bump() { return ++Carbon::Shared; }
''';

fn Run() {
  Core.Print(Cpp.Bump());
  Core.Print(ReadInSource());
}
