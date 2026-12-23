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
//   3
//   -3
//   4
//   -4
//   5
//   -5
//   6
//   -6
//   107
//   -7
//
// An adapter has the object representation of the type that it adapts, and the
// implementations of virtual functions are a part of it (docs/design/classes.md,
// "Adapters"). So an object that converts from `partial A` to `A`, where `A` is
// an adapter, gets the vtable pointer of the class at the end of the chain of
// adapters, whether the conversion is implicit or explicit.

import Core library "io";

base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  virtual fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
base class Derived {
  extend base: Shape;
  fn Make(n: i32) -> partial Self { return {.base = Shape.Make(n)}; }
  override fn Get(self) -> i32 { return 100 + self.n; }
}

base class Adapter {
  adapt Shape;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
}
base class AdapterOfAdapter {
  adapt Adapter;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
}
base class AdapterOfConst {
  adapt const Shape;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
}
base class AdapterOfDerived {
  adapt Derived;
  fn Make(n: i32) -> partial Self { return Derived.Make(n) as (partial Self); }
}
base class AdapterOf(T: type) { adapt T; }

fn MakeAdapterOf(n: i32) -> partial AdapterOf(Adapter) {
  return Shape.Make(n) as (partial AdapterOf(Adapter));
}

fn Implicit() {
  var a: Adapter = Adapter.Make(1);
  Core.Print((a as Shape).Get());
}
fn Explicit() {
  var a: Adapter = Adapter.Make(2) as Adapter;
  Core.Print((a as Shape).Get());
}
fn Twice() {
  var a: AdapterOfAdapter = AdapterOfAdapter.Make(3);
  Core.Print((a as Shape).Get());
}
fn OfConst() {
  var a: AdapterOfConst = AdapterOfConst.Make(4);
  Core.Print((a as const Shape).Get());
}
fn OfGeneric() {
  var a: AdapterOf(Adapter) = MakeAdapterOf(5);
  Core.Print((a as Shape).Get());
}
fn Element() {
  var a: (Adapter, i32) = (Adapter.Make(6), 0);
  Core.Print((a.0 as Shape).Get());
}
// The class at the end of the chain is the derived one.
fn OfDerived() {
  var a: AdapterOfDerived = AdapterOfDerived.Make(7);
  Core.Print((a as Derived).Get());
}

fn Run() -> i32 {
  Implicit();
  Explicit();
  Twice();
  OfConst();
  OfGeneric();
  Element();
  OfDerived();
  return 0;
}
