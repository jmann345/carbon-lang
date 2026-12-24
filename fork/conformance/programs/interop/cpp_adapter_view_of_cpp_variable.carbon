// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL C++ code that names a view of a C++ variable with an adapter gets the C++ variable, which has another type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// A view of a C++ variable with an adapter of its type, which C++ code names.

import Core library "io";
import Cpp;

inline Cpp '''c++
int number = 3;
''';

class Printable {
  adapt i32;
  fn Get(self) -> i32 { return self as i32; }
}

let ref printable: Printable = Cpp.number as Printable;

inline Cpp '''c++
int CallView() { return Carbon::printable.Get(); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.CallView());
  return 0;
}
