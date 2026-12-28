// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   0
//   22
//
// Selecting the const member must keep the right operand read-only. If only
// the left operand becomes const, the free operator wins and takes a copy.

import Core library "io";
import Cpp inline '''c++
#include <type_traits>
inline int copies = 0;
inline int Copies() { return copies; }

struct Right {
  int n;
  explicit Right(int i) : n(i) {}
  Right(const Right& y) : n(y.n) { ++copies; }
};
struct Left {
  int n;
  explicit Left(int i) : n(i) {}
  int operator+(const Right& y) { return 100 + n + y.n; }
  int operator+(const Right& y) const { return n + y.n; }
};

template<class L> requires std::is_same_v<L, const Left>
int operator+(L&& x, Right&& y) { return x.n + ++y.n; }
''';

fn Sum[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U) -> i32 {
  return x + y;
}

fn Run() {
  var x: Cpp.Left = Cpp.Left.Left(20);
  var y: Cpp.Right = Cpp.Right.Right(22);
  Core.Print(Sum(x, y));
  Core.Print(Cpp.Copies());
  Core.Print(y.n);
}
