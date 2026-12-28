// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   40
//   1
//   42
//   1
//   40
//
// Copying Number is valid. The selected var parameter would instead need
// a copy of Base, whose constructor is protected.

import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
inline int Copies() { return copies; }
struct Base {
  int n;
  explicit Base(int i) : n(i) {}
 protected:
  Base(const Base& x) : n(x.n) { ++copies; }
};
struct Number : Base {
  explicit Number(int i) : Base(i) {}
  Number(const Number&) = default;
};
inline int operator+(int k, Base&& x) { return 100 + (x.n += k); }
inline int operator+(int k, const Base&& x) { return x.n + k; }
''';

fn Add[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U) -> i32 {
  return x + y;
}

fn Run() {
  var x: Cpp.Number = Cpp.Number.Number(40);
  var y: Cpp.Number = x.(Core.Copy.Op)();
  Core.Print(y.n);
  Core.Print(Cpp.Copies());
  Core.Print(Add(2 as i32, x));
  Core.Print(Cpp.Copies());
  Core.Print(x.n);
}
