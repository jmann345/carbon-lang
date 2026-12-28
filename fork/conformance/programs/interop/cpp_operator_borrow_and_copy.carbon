// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH the checked call writes the receiver and copies the other operand
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   241
//   0
//   20
//   21

// Both operands can bind to const parameters. Even though Offset can
// be copied, a checked call must select the same overload as a direct call.
import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
struct Offset {
  int n;
  explicit Offset(int i) : n(i) {}
  Offset(const Offset& x) : n(x.n) { ++copies; }
};
struct Number {
  int n;
  explicit Number(int i) : n(i) {}
  Number(const Number&) = delete;
  int operator+(Offset&& y) { return 100 + (++n) + (++y.n); }
  int operator+(Offset&& y) const { return n + (++y.n); }
  int operator+(const Offset&& y) const { return 200 + n + y.n; }
};
inline int Copies() { return copies; }
''';

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Run() {
  var x: Cpp.Number = Cpp.Number.Number(20);
  var y: Cpp.Offset = Cpp.Offset.Offset(21);
  Core.Print(Checked(x, y));
  Core.Print(Cpp.Copies());
  Core.Print(x.n);
  Core.Print(y.n);
}
