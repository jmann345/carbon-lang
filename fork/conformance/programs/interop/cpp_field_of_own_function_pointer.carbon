// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL a field can't be initialized with a C++ function pointer to a function of its own class, which needs the complete class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// The initializer of a field is a function of the same class, as a C++ function
// pointer. In C++, `struct C { static int F(); int (*a)() = F; };` is valid. The
// same with a function of a member class works (`Inner.F`).

import Core library "io";
import Cpp inline '''c++
using Fn = int (* _Nonnull)();
inline int Call(Fn f) { return f(); }
''';

class C {
  fn F() -> i32 { return 5; }
  var a: Cpp.Fn = F;
}

fn Run() -> i32 {
  var c: C = {};
  Core.Print(Cpp.Call(c.a));
  return 0;
}
