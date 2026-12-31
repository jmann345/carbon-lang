// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   150
//   250
//   500
//   150
//   300
//   150
//   300
//   600
//
// `f16` and C++'s `_Float16` are the same type: C++ chooses the overload for it,
// deduces it, and reads and writes an `f16` of Carbon through pointers and
// references, and the same from C++ to Carbon.

import Core library "io";
import Cpp inline '''c++
inline int Overloaded(float) { return 1; }
inline int Overloaded(_Float16) { return 2; }

inline int Read(const _Float16* p) { return static_cast<int>(*p * 100); }
inline void Set(_Float16& r) { r = static_cast<_Float16>(2.5); }

template <typename T> T Same(T value) { return value; }
template <typename T> void Double(T& value) { value = value + value; }

template <typename T> struct Box {
  T value;
  Box(T v) : value(v) {}
  T Twice() const { return value + value; }
};

struct Shape {
  virtual ~Shape() = default;
  virtual _Float16 Area(_Float16 scale) const { return scale; }
};
''';

class Square {
  extend base: Cpp.Shape;
  override fn Area(self, scale: f16) -> f16 { return scale + scale; }
}
fn DoubleInCarbon(ref x: f16) { x = x + x; }
fn SameInCarbon[T: Core.Copy & Core.Destroy](x: T) -> T { return x; }

inline Cpp '''c++
inline int CallsCarbon() {
  _Float16 x = 3;
  Carbon::DoubleInCarbon(x);
  x = Carbon::SameInCarbon(x);
  return Read(&x);
}
inline int CallsVirtual(const Shape& shape) {
  _Float16 area = shape.Area(static_cast<_Float16>(1.5));
  return Read(&area);
}
''';

fn Run() {
  let x: f16 = 1.5;
  Core.Print(Cpp.Overloaded(x));

  var y: f16 = Cpp.Same(x);
  Core.Print(Cpp.Read(&y));
  Cpp.Set(ref y);
  Core.Print(Cpp.Read(&y));
  Cpp.Double(ref y);
  Core.Print(Cpp.Read(&y));

  let box: Cpp.Box(f16) = Cpp.Box(f16).Box(x);
  y = box.value;
  Core.Print(Cpp.Read(&y));
  y = box.Twice();
  Core.Print(Cpp.Read(&y));

  Core.Print(Cpp.CallsVirtual(Cpp.Shape.Shape()));
  let square: Square = {.base = Cpp.Shape.Shape()};
  Core.Print(Cpp.CallsVirtual(square));
  Core.Print(Cpp.CallsCarbon());
}
