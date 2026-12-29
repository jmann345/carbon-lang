// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   14
//
// `base` and `abstract` are only on the definition of a class
// (docs/design/declaring_entities.md, "Modifier keywords").

import Core library "io";

class Shape;
base class Shape { var sides: i32; }

class Triangle { extend base: Shape; }

class Counter(T: type);
abstract class Counter(T: type) {
  var count: i32;
  abstract fn Next(self) -> i32;
  virtual fn Get(self) -> i32 { return self.count; }
}

class TenCounter {
  extend base: Counter(i32);
  override fn Next(self) -> i32 { return self.base.count + 10; }
}

fn Print(counter: Counter(i32)*) {
  Core.Print(counter->Get());
  Core.Print(counter->Next());
}

fn Run() {
  let triangle: Triangle = {.base = {.sides = 3}};
  Core.Print(triangle.base.sides);
  var counter: TenCounter = {.base = {.count = 4}};
  Print(&counter);
}
