// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   -2
//   103
//   -3
//   4
//   -4
//   5
//   -5
//   6
//   -6
//
// A template can form the type `partial T` of a class that is final, or of a
// tuple. An object of that type converts to `T` like one of any `partial` type:
// it gets the vtable pointer of its class (docs/design/classes.md, "Partial class
// type"), and that of the adapted class if `T` is an adapter ("Adapters"). A
// generic adapter of `partial T` holds such an object.

import Core library "io";

base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  virtual fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
class Derived {
  extend base: Shape;
  override fn Get(self) -> i32 { return 100 + self.n; }
}
class Adapter { adapt Shape; }
class AdapterOf(T: type) { adapt T; }

fn AsPartial(template T: type, n: i32) -> partial T {
  return Shape.Make(n) as (partial T);
}
fn DerivedPartial(template T: type, n: i32) -> partial T {
  return {.base = Shape.Make(n)};
}
fn MakePair(n: i32) -> (Shape, i32) { return (Shape.Make(n), 0); }
fn PairPartial(template T: type, n: i32) -> partial T {
  return MakePair(n) as (partial T);
}

// The `partial Self` of an interface is `partial Shape` in this impl.
interface Maker { fn Make() -> partial Self; }
impl Shape as Maker {
  fn Make() -> partial Shape { return {.n = 5}; }
}

fn OfAdapter() {
  var a: Adapter = AsPartial(Adapter, 1);
  Core.Print((a as Shape).Get());
}
fn OfGenericAdapter() {
  var a: AdapterOf(Adapter) = AsPartial(AdapterOf(Adapter), 2);
  Core.Print((a as Shape).Get());
}
fn OfFinalClass() {
  var d: Derived = DerivedPartial(Derived, 3);
  Core.Print(d.Get());
}
fn OfTuple() {
  var pair: (Shape, i32) = PairPartial((Shape, i32), 4);
  Core.Print(pair.0.Get());
}
fn OfInterface() {
  var shape: Shape = Shape.(Maker.Make)();
  Core.Print(shape.Get());
}

class Holder(T: Core.Destroy) { adapt partial T; }
fn Hold(n: i32) -> Holder(Shape) { return Shape.Make(n) as Holder(Shape); }

fn OfHolder() {
  var shape: Shape = Hold(6) as Shape;
  Core.Print(shape.Get());
}

fn Run() -> i32 {
  OfAdapter();
  OfGenericAdapter();
  OfFinalClass();
  OfTuple();
  OfInterface();
  OfHolder();
  return 0;
}
