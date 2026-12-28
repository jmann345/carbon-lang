// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL C++ cannot import a renamed function with a using-declaration
// EXPECT-EXIT: 8

import Cpp;

inline Cpp '''c++
inline int Read() { return 7; }
namespace lib {
inline int Get() { return 8; }
}
''';

alias Read = Cpp.lib.Get;

// Import the name that Carbon declares. Importing Get under its original
// name would let the call below find the global Read instead.
inline Cpp '''c++
namespace client {
using Carbon::Read;
int CallRead() { return Read(); }
}
int Use() { return client::CallRead(); }
''';

fn Run() -> i32 {
  return Cpp.Use();
}
