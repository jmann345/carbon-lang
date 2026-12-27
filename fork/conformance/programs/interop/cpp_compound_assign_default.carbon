// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   21
//
// `a += b` on a C++ class means `a = a + b` when the class has `operator+`
// and an assignment but no `operator+=` (docs/design/assignment.md,
// "Defaults"), and calls the class's own `operator+=` when it has one.

import Core library "io";
import Cpp;

inline Cpp '''
struct OnlyPlus {
  explicit OnlyPlus(int k) : n(k) {}
  int n;
  OnlyPlus operator+(const OnlyPlus& o) const { return OnlyPlus(n + o.n); }
};
struct OwnPlusAssign {
  explicit OwnPlusAssign(int k) : n(k) {}
  int n;
  OwnPlusAssign operator+(const OwnPlusAssign& o) const {
    return OwnPlusAssign(n + o.n);
  }
  OwnPlusAssign& operator+=(const OwnPlusAssign& o) {
    n += o.n * 10;
    return *this;
  }
};
''';

fn Run() -> i32 {
  var a: Cpp.OnlyPlus = Cpp.OnlyPlus.OnlyPlus(3);
  let b: Cpp.OnlyPlus = Cpp.OnlyPlus.OnlyPlus(4);
  a += b;
  Core.Print(a.n);
  var c: Cpp.OwnPlusAssign = Cpp.OwnPlusAssign.OwnPlusAssign(1);
  let d: Cpp.OwnPlusAssign = Cpp.OwnPlusAssign.OwnPlusAssign(2);
  c += d;
  Core.Print(c.n);
  return 0;
}
