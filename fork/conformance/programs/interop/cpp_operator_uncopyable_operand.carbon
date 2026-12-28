// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   141
//   141
//   21

// Neither operator can copy the right operand into a mutable parameter.
import Core library "io";
import Cpp inline '''c++
struct Right {
  int n;
  explicit Right(int i) : n(i) {}
  Right(const Right&) = delete;
};
struct Left {
  int n;
  explicit Left(int i) : n(i) {}
  int operator+(Right&& y) const { return n + ++y.n; }
  int operator+(const Right&& y) const { return n + y.n + 100; }
  void operator+=(Right&& y) & { n += ++y.n; }
  void operator+=(const Right&& y) & { n += y.n + 100; }
};
''';

fn Sum[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U) -> i32 {
  return x + y;
}
fn Accumulate[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Run() {
  var x: Cpp.Left = Cpp.Left.Left(20);
  var y: Cpp.Right = Cpp.Right.Right(21);
  Core.Print(Sum(x, y));
  Accumulate(ref x, y);
  Core.Print(x.n);
  Core.Print(y.n);
}
