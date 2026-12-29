// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL an object of an adapter of `partial Shape` does not get its vtable pointer when it converts to `Shape`, so a virtual call crashes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// The object in an adapter of a `partial` class stays partial. The conversion to
// the class completes it, and fills in the vtable pointer
// (docs/design/classes.md, "Partial class type").

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class AdapterOfPartial {
  adapt partial Shape;
  fn Make(n: i32) -> Self { return Shape.Make(n) as Self; }
}

fn Read(shape: Shape) -> i32 { return shape.Get(); }

fn Run() -> i32 {
  var shape: Shape = AdapterOfPartial.Make(3) as Shape;
  Core.Print(shape.Get());
  Core.Print(Read(AdapterOfPartial.Make(4) as Shape));
  return 0;
}
