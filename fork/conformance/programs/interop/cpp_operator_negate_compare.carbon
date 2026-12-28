// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH checked negation and equality write through a borrowed value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -40
//   40
//   -40
//   40
//   1
//   40
//
// Both operations can use the const overload. Check the source after
// each call, resetting it before the comparison to isolate that call.

import Core library "io";
import Cpp inline '''c++
struct C {
  int n;
  C(int i) : n(i) {}
  C(const C&) = default;
  int operator-() { return 1000 + ++n; }
  int operator-() const { return -n; }
  bool operator==(int k) { ++n; return false; }
  bool operator==(int k) const { return n == k; }
  bool operator!=(int k) { ++n; return false; }
  bool operator!=(int k) const { return n != k; }
};
''';

fn DirectNeg(x: Cpp.C) -> i32 { return -x; }
fn Neg[T: Core.Negate where .Result = i32](x: T) -> i32 { return -x; }
fn Eq[T: Core.EqWith(i32)](x: T) -> bool { return x == (40 as i32); }

fn B(b: bool) -> i32 {
  if (b) { return 1; }
  return 0;
}

fn Run() {
  var x: Cpp.C = Cpp.C.C(40);
  Core.Print(DirectNeg(x));
  Core.Print(x.n);
  Core.Print(Neg(x));
  Core.Print(x.n);
  x.n = 40;
  Core.Print(B(Eq(x)));
  Core.Print(x.n);
}
