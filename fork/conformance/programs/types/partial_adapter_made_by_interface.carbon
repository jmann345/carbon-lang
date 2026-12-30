// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL a checked generic does not store the vtable pointer when it completes an object that a function of an interface returns
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// `Build` converts a `partial Wrap(T)` to `Wrap(T)`, which fills in the vtable
// pointer (docs/design/classes.md, "Partial class type"). That is the one of the
// class `T`.

import Core library "io";

base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  virtual fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

interface Maker { fn Make(n: i32) -> partial Self; }

base class Wrap(T: Core.Destroy) { adapt T; }
impl Wrap(Shape) as Maker {
  fn Make(n: i32) -> partial Wrap(Shape) {
    return Shape.Make(n) as (partial Wrap(Shape));
  }
}

fn Build[T: Core.Destroy where Wrap(.Self) impls Maker]
    (unused p: T*, n: i32) -> Wrap(T) {
  return Wrap(T).(Maker.Make)(n);
}

fn Run() {
  var shape: Shape = Shape.Make(1);
  var wrap: Wrap(Shape) = Build(&shape, 3);
  Core.Print((wrap as Shape).Get());
}
