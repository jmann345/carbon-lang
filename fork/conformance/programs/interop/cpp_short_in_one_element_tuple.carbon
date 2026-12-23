// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when the only element of a tuple is the result of a C++ function that returns a `short`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//
// The C++ thunk writes a `short` or `bool` to an address, and a tuple with one
// element is initialized by copy.

import Core library "io";
import Cpp inline '''c++
inline short GetShort() { return 11; }
inline bool GetBool() { return true; }
''';

fn Run() -> i32 {
  var small: (i16,) = (Cpp.GetShort(),);
  Core.Print(small.0 as i32);
  var flag: {.b: bool} = {.b = Cpp.GetBool()};
  if (flag.b) { Core.Print(12); }
  return 0;
}
