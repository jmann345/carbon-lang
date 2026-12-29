// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL an object of an adapter that is a constant has no vtable pointer if the adapted class inherits it, so a virtual call crashes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   703
//   703
//
// An object of an adapter has the implementations of virtual functions of the
// adapted class, whether its fields are constants or not.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

base class Square {
  extend base: Shape;
  var side: i32;
  override fn Get(self) -> i32 { return self.n + self.side * 100; }
}

base class Adapter { adapt Square; }

class On { extend base: Adapter; }

fn FromParameter(n: i32) -> On {
  return {.base = ({.base = {.n = n}, .side = 7} as (partial Square)) as
              (partial Adapter)};
}

fn FromConstant() -> On {
  return {.base = ({.base = {.n = 3}, .side = 7} as (partial Square)) as
              (partial Adapter)};
}

fn Run() -> i32 {
  var from_parameter: On = FromParameter(3);
  Core.Print((from_parameter.base as Square).Get());
  var from_constant: On = FromConstant();
  Core.Print((from_constant.base as Square).Get());
  return 0;
}
