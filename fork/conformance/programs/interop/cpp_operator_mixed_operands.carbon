// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH addition copies its operand and subtraction writes to the borrowed receiver
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   141
//   0
//   -2
//   1
//   20
//   21
//
// Addition can borrow both operands. Subtraction requires a mutable
// Offset, but the unqualified mutating receiver must stay ineligible.

import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
inline int Copies() { return copies; }
struct Offset {
  int n;
  explicit Offset(int i) : n(i) {}
  Offset(const Offset& x) : n(x.n) { ++copies; }
};
struct Total {
  int n;
  explicit Total(int i) : n(i) {}
  Total(const Total&) = delete;
  int operator+(Offset&& y) const { return n + ++y.n; }
  int operator+(const Offset&& y) const { return 100 + n + y.n; }
  int operator-(Offset&& y) { return 100 + ++n - ++y.n; }
  int operator-(Offset&& y) const { return n - ++y.n; }
};
''';

fn Add[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Sub[U: type, T: Core.SubWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x - y;
}

fn Run() {
  var x: Cpp.Total = Cpp.Total.Total(20);
  var y: Cpp.Offset = Cpp.Offset.Offset(21);
  Core.Print(Add(x, y));
  Core.Print(Cpp.Copies());
  Core.Print(Sub(x, y));
  Core.Print(Cpp.Copies());
  Core.Print(x.n);
  Core.Print(y.n);
}
