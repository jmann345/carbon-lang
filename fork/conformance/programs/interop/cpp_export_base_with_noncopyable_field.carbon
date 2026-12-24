// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at an assertion in Clang when C++ uses a class whose base class has a field of a C++ class that can't be copied
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// The base class of a Carbon class has a field of a C++ class with a deleted
// copy constructor. So the Carbon class has none in C++ either
// (https://eel.is/c++draft/class.copy.ctor#10).

import Core library "io";
import Cpp inline '''c++
struct NoCopy {
  NoCopy();
  NoCopy(const NoCopy&) = delete;
};
''';

base class Base { var field: Cpp.NoCopy; }
class Derived { extend base: Base; }

inline Cpp '''
int IsCopyable() { return __is_constructible(Carbon::Derived, const Carbon::Derived&); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.IsCopyable());
  return 0;
}
