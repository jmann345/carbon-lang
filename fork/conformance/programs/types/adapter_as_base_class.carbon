// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   50
//   5
//   60
//   6
//   7
//   8
//   10
//   11
//   -11
//   -10
//   -8
//   -9
//   -7
//   -6
//   -5
//   -4
//   -3
//   -2
//   -1
//
// An object of a class that extends an adapter holds an object of the adapted
// class. The derived class can't override the functions of that class
// (docs/design/classes.md, "Adapters"), so a virtual call on that object finds
// them, however the object came to be, and whether or not the derived class has
// virtual functions of its own.

import Core library "io";

base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  virtual fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.Get()); } }
}
base class Adapter {
  adapt Shape;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
  fn MakeComplete(n: i32) -> Self { return Make(n); }
}

base class Plain {
  extend base: Adapter;
  fn MakePlain(n: i32) -> partial Self { return {.base = Adapter.Make(n)}; }
}
class OnPlain { extend base: Plain; }

base class Dynamic {
  extend base: Adapter;
  virtual fn Own(unused self) -> i32 { return 50; }
  fn MakeDynamic(n: i32) -> partial Self { return {.base = Adapter.Make(n)}; }
}
class OnDynamic {
  extend base: Dynamic;
  override fn Own(unused self) -> i32 { return 60; }
}

base class AdapterOf(T: Core.Destroy) { adapt T; }
class OnGeneric { extend base: AdapterOf(Shape); }
fn MakeAdapterOf(n: i32) -> partial AdapterOf(Shape) {
  return Shape.Make(n) as (partial AdapterOf(Shape));
}

// The base class is not known here, and holds a complete object already.
class OnAdapterOf(T: Core.Destroy) { extend base: AdapterOf(T); }
interface Maker { fn New() -> Self; }
impl Shape as Maker { fn New() -> Self { return Shape.Make(8); } }
fn MakeOnAdapterOf[T: Maker & Core.Destroy](unused source: T*) -> OnAdapterOf(T) {
  return {.base = T.(Maker.New)() as AdapterOf(T)};
}

// An object of an abstract class is only ever the base of another one.
abstract class AbstractAdapter {
  adapt Shape;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
}
base class OnAbstract {
  extend base: AbstractAdapter;
  fn MakeOnAbstract(n: i32) -> partial Self {
    return {.base = AbstractAdapter.Make(n)};
  }
}

fn Print(adapter: Adapter*) { Core.Print((*adapter as Shape).Get()); }
fn PrintOwn(dynamic: Dynamic*) { Core.Print(dynamic->Own()); }

fn Run() -> i32 {
  var complete_base: Plain = {.base = Adapter.MakeComplete(1)};
  Print(&complete_base.base);
  var partial_base: Plain = {.base = Adapter.Make(2)};
  Print(&partial_base.base);
  var from_partial: Plain = Plain.MakePlain(3);
  Print(&from_partial.base);
  var dynamic: Dynamic = Dynamic.MakeDynamic(4);
  Print(&dynamic.base);
  PrintOwn(&dynamic);
  var on_dynamic: OnDynamic = {.base = Dynamic.MakeDynamic(5)};
  Print(&on_dynamic.base.base);
  PrintOwn(&on_dynamic);
  var on_plain: OnPlain = {.base = Plain.MakePlain(6)};
  Print(&on_plain.base.base);
  var on_generic: OnGeneric = {.base = MakeAdapterOf(7)};
  Core.Print((on_generic.base as Shape).Get());
  var shape: Shape = Shape.Make(9);
  var in_generic: OnAdapterOf(Shape) = MakeOnAdapterOf(&shape);
  Core.Print((in_generic.base as Shape).Get());
  var on_abstract: OnAbstract = {.base = AbstractAdapter.Make(10)};
  Core.Print((on_abstract.base as Shape).Get());
  var from_partial_on_abstract: OnAbstract = OnAbstract.MakeOnAbstract(11);
  Core.Print((from_partial_on_abstract.base as Shape).Get());
  return 0;
}
