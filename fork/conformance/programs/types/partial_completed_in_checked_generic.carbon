// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL a checked generic does not store the vtable pointer when it completes an object whose class only a specific tells
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// The conversion from `partial Wrap(T)` to `Wrap(T)` fills in the vtable pointer
// (docs/design/classes.md, "Partial class type"), which is that of the class
// `T`. The object from `Plain` has none.

import Core library "io";

base class Wrap(T: Core.Destroy) { adapt T; }

interface Source(T: Core.Destroy) {
  fn Make(n: i32) -> partial Wrap(T);
}

fn Complete[T: Core.Destroy, S: Source(T)]
    (unused source: S, unused p: T*, n: i32) -> Wrap(T) {
  return S.(Source(T).Make)(n);
}

base class Plain {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}
base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  virtual fn Get(self) -> i32 { return self.n; }
}

class Maker {}
impl Maker as Source(Plain) {
  fn Make(n: i32) -> partial Wrap(Plain) {
    return Plain.Make(n) as (partial Wrap(Plain));
  }
}
impl Maker as Source(Shape) {
  fn Make(n: i32) -> partial Wrap(Shape) {
    return Shape.Make(n) as (partial Wrap(Shape));
  }
}

fn Run() -> i32 {
  var plain: Plain = Plain.Make(1);
  var a: Wrap(Plain) = Complete({} as Maker, &plain, 3);
  Core.Print((a as Plain).n);
  var shape: Shape = Shape.Make(2);
  var b: Wrap(Shape) = Complete({} as Maker, &shape, 4);
  Core.Print((b as Shape).Get());
  return 0;
}
