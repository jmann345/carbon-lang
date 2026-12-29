// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   1
//   2
//   3
//
// A struct can have a field that is named `base`. That is an object of its own,
// and not the object of a base class that a derived class completes.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Adapter { adapt Shape; }

fn Read(parts: {.base: Adapter, .k: i32}) -> i32 {
  return (parts.base as Shape).Get() + parts.k;
}

fn Show[template T: type](parts: T) {
  Core.Print((parts.base as Shape).Get());
}

fn Run() -> i32 {
  var adapter: Adapter = ({.n = 1} as Shape) as Adapter;
  Core.Print(Read({.base = adapter, .k = 10}));
  Show({.base = adapter});

  var with_shape: {.base: Shape} = {.base = Shape.Make(2)};
  Core.Print(with_shape.base.Get());
  var with_adapter: {.base: Adapter} =
      {.base = Shape.Make(3) as (partial Adapter)};
  Core.Print((with_adapter.base as Shape).Get());
  return 0;
}
