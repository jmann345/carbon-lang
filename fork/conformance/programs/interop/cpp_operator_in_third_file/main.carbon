// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   122
//   12
//   1001
//   10
//
// This is neither the file of X nor that of Own, whose file has the operators.

import library "x";
import library "own";
import Core library "io";
import Cpp;

inline Cpp '''c++
struct Derived : Carbon::Own {};
struct ToOwn {
  operator Carbon::Own() const;
};

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };

inline int Add(const Carbon::X& x, const Carbon::Own& own) { return x + own; }

inline int AddDerived(const Carbon::X& x, int n) {
  Derived derived;
  derived.n = n;
  return x + derived;
}

inline int AddAssign(Carbon::X x, const Carbon::Own& own) {
  x += own;
  x += own;
  return x.v;
}

inline int Compare(const Carbon::X& x) {
  Carbon::Own same;
  same.n = x.v;
  Carbon::Own other;
  other.n = x.v + 1;
  return 1000 * (x == same) + 100 * (x == other) + 10 * (same != x) +
         (x != other);
}

// No operand is an Own here, so there is no operator to find.
inline int Concepts() {
  return 10 * CanAdd<Carbon::X, Derived> + CanAdd<Carbon::X, ToOwn>;
}
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  let own: Own = {.n = 1};
  Core.Print(Cpp.Add(x, own));
  Core.Print(Cpp.AddDerived(x, 12));
  Core.Print(Cpp.AddAssign(x, own));
  Core.Print(Cpp.Compare(x));
  Core.Print(Cpp.Concepts());
  return 0;
}
