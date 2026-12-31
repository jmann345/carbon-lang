// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH the argument converts to an object of the class and not to the reference, so another conversion function can be chosen
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   3
//   3
//
// For a parameter `Any&&`, C++ doesn't consider a conversion function that
// returns a `const Any&`. The constructor of `Any` makes the object, also if two
// other conversion functions are equally good for overload resolution.

import Core library "io";
import Cpp inline '''c++
struct Any {
  int v;
  Any(int v) : v(v) {}
  template <class U> Any(U&&) : v(3) {}
};
inline Any shared(4);
struct Source {
  operator Any() const { return Any(1); }
  operator const Any&() { return shared; }
};
struct AmbiguousSource {
  operator Any() const { return Any(1); }
  operator Any&&() const { return static_cast<Any&&>(shared); }
  operator const Any&() { return shared; }
};
inline int G(Any&& a) { return a.v; }
inline int FromCpp() {
  Source s;
  return G(s);
}
inline int AmbiguousFromCpp() {
  AmbiguousSource s;
  return G(s);
}
''';

fn Run() {
  var s: Cpp.Source = Cpp.Source.Source();
  Core.Print(Cpp.FromCpp());
  Core.Print(Cpp.G(s));
  var a: Cpp.AmbiguousSource = Cpp.AmbiguousSource.AmbiguousSource();
  Core.Print(Cpp.AmbiguousFromCpp());
  Core.Print(Cpp.G(a));
}
