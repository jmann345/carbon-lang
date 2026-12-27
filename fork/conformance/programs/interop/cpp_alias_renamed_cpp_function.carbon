// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: RUN-FAIL C++ finds the global Read instead of the function Carbon renamed Read
// EXPECT-EXIT: 8

import Cpp;

inline Cpp '''c++
inline int Read() { return 7; }
namespace lib {
inline int Get() { return 8; }
}
''';

alias Read = Cpp.lib.Get;

inline Cpp '''c++
namespace Carbon {
int CallRead() { return Read(); }
}
int Use() { return Carbon::CallRead(); }
''';

fn Run() -> i32 {
  return Cpp.Use();
}
