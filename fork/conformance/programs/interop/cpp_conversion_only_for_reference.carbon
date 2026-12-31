// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: COMPILE-FAIL the argument converts to a value of the type before the call, and that is ambiguous
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// C++ binds the parameter `Any&&` to the result of one of the conversion
// functions. A new object of the type `Any` would be ambiguous.

import Core library "io";
import Cpp inline '''c++
struct Source;
struct Any {
  int v;
  Any(int v) : v(v) {}
  template <class U> Any(U&&) : v(3) {}
};
struct Source {
  operator Any() const { return Any(7); }
  operator const Any() const { return Any(8); }
};
inline int G(Any&& a) { return a.v; }
inline int FromCpp() {
  const Source s;
  return G(s);
}
''';

fn Run() {
  let s: Cpp.Source = Cpp.Source.Source();
  Core.Print(Cpp.FromCpp());
  Core.Print(Cpp.G(s));
}
