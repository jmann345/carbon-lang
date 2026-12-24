// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ does not get a Carbon alias of a C++ function, and uses another function of that name
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   8
//
// Carbon's `Limit` is the function in the namespace `other`. C++ code in
// `namespace Carbon` must find that one too, and not the global function.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Limit() { return 7; }
namespace other {
inline int Limit() { return 8; }
}
''';

alias Limit = Cpp.other.Limit;

inline Cpp '''c++
namespace Carbon {
int Use() { return Limit(); }
}
int CallUse() { return Carbon::Use(); }
''';

fn Run() -> i32 {
  Core.Print(Limit());
  Core.Print(Cpp.CallUse());
  return 0;
}
