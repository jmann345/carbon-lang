// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp;

class Data { var a: i64; var n: i32; }
class Adapter { adapt Data; }
class Generic(T: type) { adapt T; }
choice Shape { None, Circle(radius: i32) }

fn MakeAdapter(n: i32) -> Adapter {
  return ({.a = 1, .n = n} as Data) as Adapter;
}
fn GetAdapter(p: Adapter*) -> i32 { return (*p as Data).n; }
fn MakeGeneric(n: i32) -> Generic(i32) { return (n + 0) as Generic(i32); }
fn GetGeneric(p: Generic(i32)*) -> i32 { return *p as i32; }
fn MakeShape(n: i32) -> Shape { return Shape.Circle(n); }
fn GetShape(p: Shape*) -> i32 {
  match (*p) {
    case .Circle(radius: i32) => { return radius; }
    default => { return 0; }
  }
}

// Copies and destroys objects in Carbon.
fn UseShape() -> i32 {
  var shape: Shape = MakeShape(3);
  var copy: Shape = shape;
  var unused adapter: Adapter = MakeAdapter(3);
  return GetShape(&copy);
}

inline Cpp '''c++
inline Carbon::Adapter CopyAdapter(Carbon::Adapter a) { return a; }
inline Carbon::Shape CopyShape(Carbon::Shape s) { return s; }
''';

fn CopyShapeInCpp(n: i32) -> Shape { return Cpp.CopyShape(MakeShape(n)); }
fn CopyAdapterInCpp(n: i32) -> i32 {
  var copy: Adapter = Cpp.CopyAdapter(MakeAdapter(n));
  return GetAdapter(&copy);
}
