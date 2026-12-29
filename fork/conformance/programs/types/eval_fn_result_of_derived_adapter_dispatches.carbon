// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL an object of an adapter that is made at compile time has no vtable pointer if the adapted class inherits it, so a virtual call crashes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   703
//   704
//
// An adapter shares the implementations of virtual functions with the class that
// it adapts (docs/design/classes.md, "Adapters"), also for an object that an
// `eval fn` makes.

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

fn Run() -> i32 {
  var a: Adapter = MakeAdapter(3);
  Core.Print((a as Square).Get());
  var on: On = MakeOn(4);
  Core.Print((on.base as Square).Get());
  return 0;
}
