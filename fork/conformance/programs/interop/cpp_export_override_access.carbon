// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   10
//   1112
//   0
//   2021
//
// An exported override keeps the access of the C++ virtual it overrides.
// Shape can call both non-public virtuals. A subclass of Polygon can call
// the protected one, and an unrelated caller can call only the public one.

import Core library "io";
import Cpp inline '''c++
struct Shape {
  virtual int Sides() { return 1; }
  int Details() { return 100 * Corners() + Code(); }

 protected:
  virtual int Corners() { return 2; }

 private:
  virtual int Code() { return 3; }
};
''';

base class Polygon {
  extend base: Cpp.Shape;
  var sides: i32;
  override fn Sides(ref self) -> i32 { return self.sides; }
  override fn Corners(ref self) -> i32 { return self.sides + 1; }
  override fn Code(ref self) -> i32 { return self.sides + 2; }
}

inline Cpp '''c++
int Direct(Carbon::Polygon& p) { return p.Sides(); }
int ViaBase(Shape& s) { return s.Sides(); }
int ViaDetails(Shape& s) { return s.Details(); }

template <typename T>
auto TryCorners(T& p, int) -> decltype(p.Corners()) { return p.Corners(); }
template <typename T>
int TryCorners(T&, long) { return 0; }
int Outside(Carbon::Polygon& p) { return TryCorners(p, 0); }

struct Child : Carbon::Polygon {
  template <typename T>
  static auto TryCode(T& p, int) -> decltype(p.Code()) { return p.Code(); }
  template <typename T>
  static int TryCode(T&, long) { return 0; }

  int Inside() { return 100 * Sides() + Corners() + TryCode(*this, 0); }
};

int ViaChild() {
  Child child;
  child.sides = 20;
  return child.Inside();
}
''';

fn Run() {
  var p: Polygon = {.base = Cpp.Shape.Shape(), .sides = 10};
  Core.Print(Cpp.Direct(ref p));
  Core.Print(Cpp.ViaBase(ref p));
  Core.Print(Cpp.ViaDetails(ref p));
  Core.Print(Cpp.Outside(ref p));
  Core.Print(Cpp.ViaChild());
}
