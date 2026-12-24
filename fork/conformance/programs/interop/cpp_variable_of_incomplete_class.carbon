// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes if C++ code of the file that declares a variable of a Carbon class only binds a reference to it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// C++ code returns a reference to a variable of a Carbon class, for which it does
// not need to know the members of the class.

import Core library "io";
import Cpp;

class Position {
  var x: i32;
}

var position: Position = {.x = 3};

inline Cpp '''c++
inline const Carbon::Position& GetPosition() { return Carbon::position; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.GetPosition().x);
  return 0;
}
