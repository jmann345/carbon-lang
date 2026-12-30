// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Class hierarchies — inheritance, virtual dispatch, `partial`, vtables
// KNOWN-FAIL: RUN-FAIL an implicit conversion from `partial Shape` stores no vtable pointer in an object that an adapter of `partial Shape` returned
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// `as (partial Shape)` leaves the object of the adapter partial. The conversion
// to `Shape` completes it, also if it isn't written.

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

fn Print(p: const Shape*) { Core.Print(p->Get()); }

fn Run() {
  var shape: Shape = HoldsPartial.Make(1) as (partial Shape);
  Print(&shape);
}
