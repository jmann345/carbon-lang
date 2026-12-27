// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// A call inside namespace Carbon finds the alias. The double overload
// was declared after that alias, so the call still converts to int.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Read(int) { return 1; }
''';

alias Read = Cpp.Read;

inline Cpp '''c++
inline int Read(double) { return 2; }
namespace Carbon {
int Use() { double d = 0.5; return Read(d); }
}
int CallUse() { return Carbon::Use(); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.CallUse());
  return 0;
}
