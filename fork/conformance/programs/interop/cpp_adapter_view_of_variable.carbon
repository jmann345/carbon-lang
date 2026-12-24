// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   5
//   1
//
// C++ code names a variable and a view of it with an adapter of its class. Each
// name has its own type, and both refer to the same object.

import Core library "io";
import Cpp;

class Length {
  var meters: i32;
}

class Printable {
  adapt Length;
  fn Get(self) -> i32 { return (self as Length).meters; }
}

var length: Length = {.meters = 3};
let ref printable: Printable = length as Printable;

inline Cpp '''c++
inline int ReadVariable() { return Carbon::length.meters; }
inline int CallView() { return Carbon::printable.Get(); }
inline void Write(int meters) { Carbon::length.meters = meters; }
inline int IsSame() {
  return static_cast<const void*>(&Carbon::length) ==
         static_cast<const void*>(&Carbon::printable);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.ReadVariable());
  Core.Print(Cpp.CallView());
  Cpp.Write(5);
  Core.Print(Cpp.CallView());
  Core.Print(Cpp.IsSame());
  return 0;
}
