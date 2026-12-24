// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// A C++ `using` declaration of a view of a Carbon variable.

import Core library "io";
import Cpp;

var num: i32 = 3;
let ref view: const i32 = num;

inline Cpp '''c++
using Carbon::view;
inline int Read() { return view; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Read());
  return 0;
}
