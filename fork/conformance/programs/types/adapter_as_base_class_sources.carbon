// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   3
//   14
//   5
//   16
//   21
//   22
//   23
//   34
//   25
//   36
//
// "The constructor for a derived class may construct values from a partial class
// type of the class' immediate base type or the full type"
// (docs/design/classes.md, "Usage"). So the object of the base class can come from
// a value or a variable of the `partial` type, from the base of another object, or
// from a conversion to the `partial` type. Copying one adds 10. If the base class
// is an adapter, the object gets the vtable pointer of the adapted class each time.

import Core library "io";

base class Plain {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}
base class PlainAdapter {
  adapt Plain;
  fn Make(n: i32) -> partial Self { return Plain.Make(n) as (partial Self); }
}
impl partial PlainAdapter as Core.Copy {
  fn Op(self) -> Self {
    return PlainAdapter.Make((self as (partial Plain)).n + 10);
  }
}

base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  virtual fn Get(self) -> i32 { return self.n; }
}
base class ShapeAdapter {
  adapt Shape;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
}
impl partial ShapeAdapter as Core.Copy {
  fn Op(self) -> Self {
    return ShapeAdapter.Make((self as (partial Shape)).n + 10);
  }
}

class Seed { var n: i32; }
impl Seed as Core.ImplicitAs(partial PlainAdapter) {
  fn Convert(self) -> partial PlainAdapter { return PlainAdapter.Make(self.n); }
}
impl Seed as Core.ImplicitAs(partial ShapeAdapter) {
  fn Convert(self) -> partial ShapeAdapter { return ShapeAdapter.Make(self.n); }
}

base class OnPlain {
  extend base: PlainAdapter;
  fn FromValue(p: partial PlainAdapter) -> partial Self { return {.base = p}; }
  fn FromVariable(n: i32) -> partial Self {
    var p: partial PlainAdapter = PlainAdapter.Make(n);
    return {.base = p};
  }
  fn FromSeed(seed: Seed) -> partial Self { return {.base = seed}; }
  fn FromSelf(self) -> partial Self { return {.base = self.base}; }
  fn FromTemplate[template T: type](t: T) -> partial Self {
    return {.base = t};
  }
}

base class OnShape {
  extend base: ShapeAdapter;
  fn FromValue(p: partial ShapeAdapter) -> partial Self { return {.base = p}; }
  fn FromVariable(n: i32) -> partial Self {
    var p: partial ShapeAdapter = ShapeAdapter.Make(n);
    return {.base = p};
  }
  fn FromSeed(seed: Seed) -> partial Self { return {.base = seed}; }
  fn FromSelf(self) -> partial Self { return {.base = self.base}; }
  fn FromTemplate[template T: type](t: T) -> partial Self {
    return {.base = t};
  }
}

fn PrintPlain(p: OnPlain*) { Core.Print((p->base as Plain).n); }
fn PrintShape(p: OnShape*) { Core.Print((p->base as Shape).Get()); }

fn Run() -> i32 {
  var a: OnPlain = OnPlain.FromValue(PlainAdapter.Make(1));
  PrintPlain(&a);
  var b: OnPlain = OnPlain.FromVariable(2);
  PrintPlain(&b);
  var c: OnPlain = OnPlain.FromSeed({.n = 3});
  PrintPlain(&c);
  var d: OnPlain = {.base = PlainAdapter.Make(4)};
  var e: OnPlain = d.FromSelf();
  PrintPlain(&e);
  let plain_seed: Seed = {.n = 5};
  var f: OnPlain = OnPlain.FromTemplate(plain_seed);
  PrintPlain(&f);
  let plain: partial PlainAdapter = PlainAdapter.Make(6);
  var g: OnPlain = OnPlain.FromTemplate(plain);
  PrintPlain(&g);

  var h: OnShape = OnShape.FromValue(ShapeAdapter.Make(11));
  PrintShape(&h);
  var i: OnShape = OnShape.FromVariable(12);
  PrintShape(&i);
  var j: OnShape = OnShape.FromSeed({.n = 23});
  PrintShape(&j);
  var k: OnShape = {.base = ShapeAdapter.Make(24)};
  var l: OnShape = k.FromSelf();
  PrintShape(&l);
  let shape_seed: Seed = {.n = 25};
  var m: OnShape = OnShape.FromTemplate(shape_seed);
  PrintShape(&m);
  let shape: partial ShapeAdapter = ShapeAdapter.Make(26);
  var o: OnShape = OnShape.FromTemplate(shape);
  PrintShape(&o);
  return 0;
}
