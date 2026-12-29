// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   70841
//
// Copy the five active bytes of the union. The following live field
// can occupy its tail padding. Its original value of 41 must survive.

import Core library "io";
import Cpp inline '''c++
union U {
  int word;
  signed char c[5];
  explicit U(int v) : c{} {
    c[0] = v;
    c[4] = v + 1;
  }
  U(const U&) = default;
  ~U() {}
};
struct Holder {
  [[no_unique_address]] U u;
  signed char next;
  Holder(int v, int t) : u(v), next(t) {}
};
inline int Rd(const Holder& h) {
  return h.u.c[0] * 10000 + h.u.c[4] * 100 + h.next;
}
''';
fn Set[T: Core.Copy](dst: T*, src: T*) { *dst = *src; }
fn Run() -> i32 {
  var a: Cpp.Holder = Cpp.Holder.Holder(1, 41);
  var b: Cpp.Holder = Cpp.Holder.Holder(7, 61);
  Set(&a.u, &b.u);
  Core.Print(Cpp.Rd(a));
  return 0;
}
