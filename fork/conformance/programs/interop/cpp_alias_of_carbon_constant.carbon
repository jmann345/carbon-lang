// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ calls the function of the base class where Carbon declares an alias of a constant under its name
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// In `Derived`, `Get` is the number 5 and hides the function of the base class. So
// C++ must not find a function that it can call.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Shape {
  int v = 4;
  int Get() const { return v; }
};
''';

base class Derived {
  extend base: Cpp.Shape;
  alias Get = 5;
}

inline Cpp '''c++
template <typename T>
int Call(const T& t) {
  if constexpr (requires { t.Get(); }) { return t.Get(); }
  return 0;
}
int CallDerived(const Carbon::Derived& d) { return Call(d); }
''';

fn Run() -> i32 {
  var derived: Derived = {.base = Cpp.Shape.Shape()};
  Core.Print(Cpp.CallDerived(derived));
  return 0;
}
