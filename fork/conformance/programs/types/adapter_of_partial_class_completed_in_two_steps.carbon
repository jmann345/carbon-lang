// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Class hierarchies — inheritance, virtual dispatch, `partial`, vtables
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//
// `as (partial Shape)` leaves the object of the adapter partial. The conversion
// to `Shape`, or to an adapter of it, completes it, also if it isn't written.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}
base class HoldsPartial {
  adapt partial Shape;
  fn Make(n: i32) -> Self { return Shape.Make(n) as Self; }
}

base class HoldsShape { adapt Shape; }

fn Print(p: const Shape*) { Core.Print(p->Get()); }

fn Read(shape: Shape) { Core.Print(shape.Get()); }

fn Complete(n: i32) -> Shape {
  return HoldsPartial.Make(n) as (partial Shape);
}

fn Run() {
  var shape: Shape = HoldsPartial.Make(1) as (partial Shape);
  Print(&shape);
  Read(HoldsPartial.Make(2) as (partial Shape));
  var result: Shape = Complete(3);
  Print(&result);
  var pair: (Shape, i32) = (HoldsPartial.Make(4) as (partial Shape), 0);
  Print(&pair.0);
  var adapter: HoldsShape = HoldsPartial.Make(5) as (partial HoldsShape);
  Print(&adapter unsafe as Shape*);
}
