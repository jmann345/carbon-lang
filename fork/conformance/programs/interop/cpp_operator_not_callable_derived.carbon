// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   11
//   8
//   13
//   15
//   15
//   2001
//
// C++ can't call an operator that returns a tuple or a struct. That is only for
// operands of exactly the types of its `impl`, and not for derived classes.

import Core library "io";
import Cpp inline '''c++
struct Num {
  int n;
  operator int() const { return n; }
};
inline Num MakeNum() { return {5}; }
class Base { public: int operator+(int n) const { return 2000 + n; } };
''';

base class First { var n: i32; }
inline Cpp '''c++
struct Mid : Carbon::First {};
struct Low : Mid {};
''';

// The operand is of a derived class.
class X { var v: i32; }
impl X as Core.AddWith(First) where .Result = (i32, i32) {
  fn Op(self, f: First) -> (i32, i32) { return (self.v, f.n); }
}
class X2 { var v: i32; }
impl X2 as Core.AddWith(First) where .Result = (i32, i32) {
  fn Op(self, f: First) -> (i32, i32) { return (self.v, f.n); }
}
impl X2 as Core.AddWith(Cpp.Mid) where .Result = i32 {
  fn Op(self, unused m: Cpp.Mid) -> i32 { return self.v + 1; }
}
class X3 { var v: i32; }
impl X3 as Core.AddWith(First) where .Result = (i32, i32) {
  fn Op(self, f: First) -> (i32, i32) { return (self.v, f.n); }
}

// The class of the operator is a base class.
base class X4 { var v: i32; }
impl X4 as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, n: i32) -> i32 { return self.v + n; }
}
impl X4 as Core.AddWith(Cpp.Num) where .Result = {.a: i32} {
  fn Op(self, n: Cpp.Num) -> {.a: i32} { return {.a = 100 * n.n}; }
}
class D { extend base: X4; }

// The operand converts to that of the `impl`.
class X5 { extend base: Cpp.Base; var v: i32; }
impl X5 as Core.AddWith(bool) where .Result = (i32, i32) {
  fn Op(self, unused b: bool) -> (i32, i32) { return (self.v, 1); }
}

inline Cpp '''c++
inline int operator+(const Carbon::X&, const Mid&) { return 7; }
template <class T> int operator+(const Carbon::X3&, const T&) { return 8; }
struct DerivedX4 : Carbon::X4 {};

inline int AddLow(const Carbon::X& x) { return x + Low(); }
inline int AddLowToImpl(const Carbon::X2& x) { return x + Low(); }
inline int AddLowToTemplate(const Carbon::X3& x) { return x + Low(); }
inline int AddNumToDerived() {
  DerivedX4 d;
  d.v = 8;
  return d + MakeNum();
}
inline int AddToBase(const Carbon::X5& x) { return x + 1; }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.AddLow(x));
  let x2: X2 = {.v = 10};
  Core.Print(Cpp.AddLowToImpl(x2));
  let x3: X3 = {.v = 10};
  Core.Print(Cpp.AddLowToTemplate(x3));
  Core.Print(Cpp.AddNumToDerived());
  let d: D = {.base = {.v = 10}};
  Core.Print(d + Cpp.MakeNum());
  let x4: const X4 = {.v = 10};
  Core.Print(x4 + Cpp.MakeNum());
  var x5: X5 = {.base = Cpp.Base.Base(), .v = 10};
  Core.Print(Cpp.AddToBase(x5));
  return 0;
}
