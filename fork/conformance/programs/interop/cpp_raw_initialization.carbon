// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   5
//
// A constructor result starts the first lifetime. Even a viable operator=
// cannot be called before there is an object in the slot.

import Core library "io";
import Cpp inline '''c++
struct S {
  int n;
  S(int n) : n(n) {}
  S(const S& o) : n(o.n) {}
  S& operator=(const S& o) { n = o.n; assigned = 1; return *this; }
  ~S() {}
  static inline int assigned = 0;
};
inline int Assigned() { return S::assigned; }
''';
fn Run() -> i32 {
  var raw: Core.MaybeUnformed(Cpp.S);
  // The first object of `raw`: nothing is there to assign to.
  raw unsafe as Cpp.S = Cpp.S.S(5);
  Core.Print(Cpp.Assigned());
  Core.Print((raw unsafe as Cpp.S).n);
  Core.SelfDestruct(ref (raw unsafe as Cpp.S));
  return 0;
}
