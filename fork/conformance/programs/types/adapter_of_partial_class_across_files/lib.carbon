// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Square {
  extend base: Shape;
  override fn Get(self) -> i32 { return 100 + self.base.n; }
  fn Make(n: i32) -> partial Self { return {.base = Shape.Make(n)}; }
}

base class HoldsPartial {
  adapt partial Shape;
  fn Make(n: i32) -> Self { return Shape.Make(n) as Self; }
}

base class HoldsHolder {
  adapt HoldsPartial;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
}

base class GenericHolder(T: type) {
  adapt partial Square;
  fn Make(n: i32) -> Self { return Square.Make(n) as Self; }
}
