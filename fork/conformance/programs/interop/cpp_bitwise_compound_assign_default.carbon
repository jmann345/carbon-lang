// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: COMPILE-FAIL a C++ class with `operator&` and an assignment gets no default `&=`: the bitwise operators are not core interfaces that C++ classes can implement
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//
// `a &= b` on a C++ class means `a = a & b` when the class has `operator&`
// and an assignment but no `operator&=` (docs/design/assignment.md,
// "Defaults"), as `+=` does in interop/cpp_compound_assign_default.

import Core library "io";
import Cpp;

inline Cpp '''
struct OnlyAnd {
  explicit OnlyAnd(int k) : n(k) {}
  int n;
  OnlyAnd operator&(const OnlyAnd& o) const { return OnlyAnd(n & o.n); }
};
''';

fn Run() -> i32 {
  var a: Cpp.OnlyAnd = Cpp.OnlyAnd.OnlyAnd(12);
  let b: Cpp.OnlyAnd = Cpp.OnlyAnd.OnlyAnd(10);
  a &= b;
  Core.Print(a.n);
  return 0;
}
