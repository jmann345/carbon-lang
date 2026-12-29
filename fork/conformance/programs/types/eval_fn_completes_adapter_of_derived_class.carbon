// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   7
//   10
//   705
//   706
//
// An adapter of a class that inherits its virtual functions. An `eval fn` makes
// an object whose fields can be read, at compile time too. A function that runs
// makes a complete one.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

base class Square {
  extend base: Shape;
  var side: i32;
  override fn Get(self) -> i32 { return self.n + self.side * 100; }
  eval fn MakePartial(n: i32) -> partial Self {
    return {.base = {.n = n}, .side = 7};
  }
}

base class Adapter {
  adapt Square;
  eval fn Make(n: i32) -> partial Self {
    return Square.MakePartial(n) as (partial Self);
  }
}

class On { extend base: Adapter; }

eval fn MakeAdapter(n: i32) -> Adapter { return Adapter.Make(n); }
eval fn MakeOn(n: i32) -> On { return {.base = Adapter.Make(n)}; }

fn MakeAtRunTime(n: i32) -> Adapter {
  return ({.base = {.n = n}, .side = 7} as Square) as (partial Adapter);
}

fn Complete(n: i32) -> Adapter { return Adapter.Make(n); }

fn Run() -> i32 {
  var a: Adapter = MakeAdapter(3);
  Core.Print((a as Square).n);
  Core.Print((a as Square).side);

  var array_of_two: array(i32, (MakeOn(2).base as Square).n) = (1, 10);
  Core.Print(array_of_two[1]);

  var made: Adapter = MakeAtRunTime(5);
  Core.Print((made as Square).Get());
  var completed: Adapter = Complete(6);
  Core.Print((completed as Square).Get());
  return 0;
}
