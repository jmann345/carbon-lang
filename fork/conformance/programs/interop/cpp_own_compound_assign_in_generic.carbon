// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   21
//
// A C++ class's own `operator+=` is what a generic `a += b` calls, even when
// the class's `operator+`, or its assignment from the result of `+`, could not
// be used: Carbon's default compound assignment is not a candidate then
// (docs/design/assignment.md, "Defaults").

import Core library "io";
import Cpp;

inline Cpp '''
struct Sum;
struct Vec {
  explicit Vec(int k) : n(k) {}
  int n;
  Sum operator+(const Vec& o) const;
  Vec& operator+=(const Vec& o) { n += o.n * 10; return *this; }
  template <typename E> Vec& operator=(const E&) {
    static_assert(sizeof(E) == 0, "assign from an expression is not allowed");
    return *this;
  }
};
struct Sum { int n; };
inline Sum Vec::operator+(const Vec& o) const { return Sum{n + o.n}; }

struct V {
  explicit V(int k) : n(k) {}
  int n;
  V& operator+=(const V& o) { n += o.n * 10; return *this; }
};
template <typename T> auto operator+(const T& a, const T& b) {
  return a.size() + b.size();
}
''';

fn AddInGeneric[T: Core.AddAssignWith(.Self)](ref a: T, b: T) { a += b; }

fn Run() -> i32 {
  var a: Cpp.Vec = Cpp.Vec.Vec(1);
  let b: Cpp.Vec = Cpp.Vec.Vec(2);
  AddInGeneric(ref a, b);
  Core.Print(a.n);
  var c: Cpp.V = Cpp.V.V(1);
  let d: Cpp.V = Cpp.V.V(2);
  AddInGeneric(ref c, d);
  Core.Print(c.n);
  return 0;
}
