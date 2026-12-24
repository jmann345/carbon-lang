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
//
// The function of an impl can return `partial Shape` where the interface declares
// `Shape`. The result of a copy or a conversion through the interface is a
// `Shape`, which has the pointer to the vtable (docs/design/classes.md, "Partial
// class type").

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  impl as Core.Copy {
    fn Op(self) -> partial Self { return {.n = self.n + 1}; }
  }
}
fn Print(shape: Shape*) { Core.Print(shape->Get()); }

class Seed { var n: i32; }
impl Seed as Core.ImplicitAs(Shape) {
  fn Convert(self) -> partial Shape { return {.n = self.n}; }
}
class Other { var n: i32; }
impl Other as Core.As(Shape) {
  fn Convert(self) -> partial Shape { return {.n = self.n}; }
}

fn Run() -> i32 {
  var shape: Shape = {.n = 1};
  Print(&shape);
  var copy: Shape = shape;
  Print(&copy);
  let seed: Seed = {.n = 3};
  var converted: Shape = seed;
  Print(&converted);
  let other: Other = {.n = 4};
  var with_as: Shape = other as Shape;
  Print(&with_as);
  return 0;
}
