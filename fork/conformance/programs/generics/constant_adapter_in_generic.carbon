// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   5
//
// The object of an adapter is a constant if its initializer is one. In a
// generic, this holds for a call of an `eval fn` with a symbolic argument too.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  eval fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Adapter {
  adapt Shape;
  eval fn Make(n: i32) -> partial Self {
    return Shape.Make(n) as (partial Self);
  }
}

class Default(N: i32) { var a: Adapter = Adapter.Make(N); }

class Argument(a: Adapter) {
  fn Get() -> i32 { return (a as Shape).n; }
}

fn InGeneric(generic N: i32) -> i32 { return Argument(Adapter.Make(N)).Get(); }

fn Run() -> i32 {
  var with_default: Default(3) = {};
  Core.Print((with_default.a as Shape).n);
  Core.Print(Argument(Adapter.Make(4)).Get());
  Core.Print(InGeneric(5));
  return 0;
}
