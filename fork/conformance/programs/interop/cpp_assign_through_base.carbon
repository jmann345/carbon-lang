// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH direct replacement of a native base loses the derived object's virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   53
//   106
//   107
//
// Both fields are complete native objects, including the one with a
// virtual base. The pointer from Up instead names part of a derived object.
// The adapter also refers to that base. If replacement cannot preserve
// dispatch through the user-provided constructor, it must be diagnosed.
// A successful replacement must leave the receiver a Derived.

import Core library "io";
import Cpp inline '''c++
struct Poly {
  int n;
  explicit Poly(int n) : n(n) {}
  Poly(const Poly& other) : n(other.n) {}
  virtual int Id() const { return n; }
};
struct Derived : Poly {
  explicit Derived(int n) : Poly(n) {}
  int Id() const override { return 100 + n; }
};
struct Root { int v = 3; };
struct WithBase : virtual Root {
  int n;
  explicit WithBase(int n) : n(n) {}
  WithBase(const WithBase& other) : Root(other), n(other.n) {}
};
inline int CallId(const Poly* p) { return p->Id(); }
inline Poly* Up(Derived* d) { return d; }
inline int Read(const WithBase& b) { return b.n * 10 + b.v; }
inline void Assign(Poly* p, const Poly& v) { *p = v; }
''';

class PlainField { var p: Cpp.Poly; }
class FieldWithBase { var p: Cpp.WithBase; }

class A { adapt Cpp.Poly; }

fn Set(p: Cpp.Poly*) { (*p as A) = Cpp.Poly.Poly(7) as A; }

fn Run() -> i32 {
  var h: PlainField = {.p = Cpp.Poly.Poly(1)};
  h = {.p = Cpp.Poly.Poly(5)};
  Core.Print(Cpp.CallId(&h.p));

  var k: FieldWithBase = {.p = Cpp.WithBase.WithBase(1)};
  k = {.p = Cpp.WithBase.WithBase(5)};
  Core.Print(Cpp.Read(k.p));

  var d: Cpp.Derived = Cpp.Derived.Derived(1);
  Cpp.Assign(Cpp.Up(&d), Cpp.Poly.Poly(6));
  Core.Print(Cpp.CallId(Cpp.Up(&d)));
  Set(Cpp.Up(&d).Get());
  Core.Print(Cpp.CallId(Cpp.Up(&d)));
  return 0;
}
