// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
namespace geo {
struct Point { int x; int y; };
struct Named : Point { int id; };
}
''';

inline Cpp '''
inline geo::Point* _Nonnull NewPoint() { static geo::Point p{3, 4}; return &p; }
inline geo::Named* _Nonnull NewNamed() {
  static geo::Named n;
  n.id = 9;
  return &n;
}
''';

fn Point() -> Cpp.geo.Point* { return Cpp.NewPoint(); }
fn SumOf(p: Cpp.geo.Point*) -> i32 { return p->x + p->y; }
fn XOf(p: const Cpp.geo.Point*) -> i32 { return p->x; }
fn SetX(p: Cpp.geo.Point*, x: i32) { p->x = x; }

fn Named() -> Cpp.geo.Named* { return Cpp.NewNamed(); }
fn IdOf(n: Cpp.geo.Named*) -> i32 { return n->id; }

class Shape {
  var corner: Cpp.geo.Point*;
  var sides: i32;
}
fn Square() -> Shape { return {.corner = Point(), .sides = 4}; }

class Ref(T: type) {
  var to: T*;
  fn Get(self: Self) -> T* { return self.to; }
}
fn PointRef() -> Ref(Cpp.geo.Point) { return {.to = Point()}; }

fn FindPoint(id: i32) -> Core.Optional(Cpp.geo.Point*) {
  if (id == 0) {
    return Core.Optional(Cpp.geo.Point*).None();
  }
  return Core.Optional(Cpp.geo.Point*).Some(Point());
}

interface Kind { fn Get() -> i32; }
impl forall [T: type] T as Kind { fn Get() -> i32 { return 1; } }
impl Cpp.geo.Point as Kind { fn Get() -> i32 { return 2; } }
fn KindOf[T: type](unused p: T*) -> i32 { return T.(Kind.Get)(); }
