// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL C++ cannot call a namespace alias of a static member function
// EXPECT-EXIT: 8

import Cpp inline '''c++
struct Library {
  static int Read() { return 8; }
};
''';

alias Read = Cpp.Library.Read;

inline Cpp '''c++
int Use() { return Carbon::Read(); }
''';

fn Run() -> i32 {
  return Cpp.Use();
}
