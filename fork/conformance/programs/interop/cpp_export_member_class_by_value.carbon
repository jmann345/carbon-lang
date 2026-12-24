// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL C++ cannot use an object of a member class if a field of the enclosing class has no C++ type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// C++ uses an object of `Outer.Inner`, and nothing of `Outer`. So it does not
// matter that C++ has no type for the field of `Outer`.

import Core library "io";
import Cpp;

class Outer {
  var pair: (i32, i32);
  class Inner { var i: i32; }
}

fn Make() -> Outer.Inner { return {.i = 4}; }

inline Cpp '''
int Use() { return Carbon::Make().i; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Use());
  return 0;
}
