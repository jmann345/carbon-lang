// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL C++ does not find the name of an alias after a `using` declaration, because the declaration has the name of the variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// A C++ `using` declaration of an alias of a Carbon variable.

import Core library "io";
import Cpp;

var num: i32 = 3;
alias num_alias = num;

inline Cpp '''c++
using Carbon::num_alias;
inline int Read() { return num_alias; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Read());
  return 0;
}
