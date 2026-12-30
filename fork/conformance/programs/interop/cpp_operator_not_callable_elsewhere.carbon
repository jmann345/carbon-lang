// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   7
//   2005
//   2005
//   3005
//   2
//   105
//   15
//
// C++ can't call an operator that returns a tuple. A use that would not choose
// this operator is as without it.

import Core library "io";
import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum() { return {5}; }
class Base { public: int operator+(const Num& n) const { return 2000 + n.n; } };
struct Other { int operator+(const Num& n) const { return 3000 + n.n; } };
struct A { int a; };
struct B { int b; };
struct Both {
  int n;
  operator A() const { return {n}; }
  operator B() const { return {n}; }
};
inline Both MakeBoth() { return {5}; }
''';

// C++ can't complete this class, which has no part in `x + 1`.
class Pair { var values: (i32, i32); }

base class First { var n: i32; }
base class Second { extend base: First; }
base class Third { extend base: Second; }

class X { var v: i32; }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, n: i32) -> i32 { return self.v + n; }
}
impl X as Core.AddWith(Pair) where .Result = (i32, i32) {
  fn Op(unused self, other: Pair) -> (i32, i32) { return other.values; }
}
impl X as Core.AddWith(bool) where .Result = (i32, i32) {
  fn Op(self, unused b: bool) -> (i32, i32) { return (self.v, 1); }
}
// A `Third` is closer to a `Second` than to a `First`.
impl X as Core.AddWith(First) where .Result = (i32, i32) {
  fn Op(self, unused n: First) -> (i32, i32) { return (self.v, 1); }
}
impl X as Core.AddWith(Second) where .Result = i32 {
  fn Op(unused self, unused n: Second) -> i32 { return 2; }
}
impl X as Core.AddWith(Cpp.Num) where .Result = (i32, i32) {
  fn Op(self, n: Cpp.Num) -> (i32, i32) { return (self.v, n.n); }
}

// The operator of `X2` must not hide that of `Cpp.Base`.
class X2 { extend base: Cpp.Base; var v: i32; }
impl X2 as Core.AddWith(bool) where .Result = (i32, i32) {
  fn Op(self, unused b: bool) -> (i32, i32) { return (self.v, 1); }
}

// The operator of `X3` must not be ambiguous with that of `Other`.
base class X3 { var v: i32; }
impl X3 as Core.AddWith(bool) where .Result = (i32, i32) {
  fn Op(self, unused b: bool) -> (i32, i32) { return (self.v, 1); }
}

// Only the generic `impl` is for a `Cpp.Both`.
class X4 { var v: i32; }
impl X4 as Core.AddWith(Cpp.A) where .Result = (i32, i32) {
  fn Op(self, a: Cpp.A) -> (i32, i32) { return (self.v, a.a); }
}
impl X4 as Core.AddWith(Cpp.B) where .Result = (i32, i32) {
  fn Op(self, b: Cpp.B) -> (i32, i32) { return (self.v, b.b); }
}
interface HasN { fn N(self) -> i32; }
impl Cpp.Both as HasN { fn N(self) -> i32 { return self.n; } }
impl forall [T: HasN & Core.Copy] X4 as Core.AddWith(T) where .Result = i32 {
  fn Op(self, t: T) -> i32 { return self.v + t.N(); }
}

inline Cpp '''c++
// These are as good as the operators that C++ can't call.
inline int operator+(const Carbon::X&, bool) { return 7; }
inline int operator+(const Carbon::X&, const Num& n) { return 100 + n.n; }

struct Derived : Carbon::X3, Other {};

inline int AddInt(const Carbon::X& x) { return x + 1; }
inline int AddBool(const Carbon::X& x) { return x + true; }
inline int AddThird(const Carbon::X& x, const Carbon::Third* n) { return x + *n; }
inline int AddToBase(const Carbon::X2& x) { return x + MakeNum(); }
inline int AddToDerived() { return Derived() + MakeNum(); }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.AddInt(x));
  Core.Print(Cpp.AddBool(x));
  var x2: X2 = {.base = Cpp.Base.Base(), .v = 10};
  Core.Print(Cpp.AddToBase(x2));
  Core.Print(x2 + Cpp.MakeNum());
  Core.Print(Cpp.AddToDerived());
  var third: Third = {.base = {.base = {.n = 1}}};
  Core.Print(Cpp.AddThird(x, &third));
  Core.Print(x + Cpp.MakeNum());
  let x4: X4 = {.v = 10};
  Core.Print(x4 + Cpp.MakeBoth());
  return 0;
}
