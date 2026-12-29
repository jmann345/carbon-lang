// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if a class in a function is an argument of a C++ template
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//

import Core library "io";
import Cpp;

inline Cpp '''c++
template <class T> struct Holder { T* p; };
''';

fn Run() {
  class Local { var n: i32; }
  var local: Local = {.n = 3};
  var holder: Cpp.Holder(Local) = {.p = &local};
  Core.Print(holder.p->n);
}
