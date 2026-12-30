// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes, because it takes the conversion from overload resolution, where it is ambiguous
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//
// For a reference to a class, overload resolution in C++ only looks at the
// conversion functions of the argument, and two of them are equally good here.
// The initialization of the parameter also looks at the constructors of the
// class, and one of them is better. So the call is valid.

import Core library "io";
import Cpp inline '''c++
struct Source;
struct Any {
  int v;
  Any(int v) : v(v) {}
  template <class U> Any(U&&) : v(3) {}
};
struct Source {
  operator Any() const { return Any(1); }
  operator const Any() const { return Any(2); }
};
inline int F(const Any& a) { return a.v; }
inline int FromCpp() {
  Source s;
  return F(s);
}
''';

fn Run() -> i32 {
  var s: Cpp.Source = Cpp.Source.Source();
  Core.Print(Cpp.FromCpp());
  Core.Print(Cpp.F(s));
  return 0;
}
