// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//   20
//   30
//   30
//
// B redeclares F as abstract. C implements both slots, then D overrides
// them again. Calls through both base types must reach the final method.

import Core library "io";

base class A {
  virtual fn F(unused self) -> i32 { return 1; }
}

abstract class B {
  extend base: A;
  abstract fn F(self) -> i32;
}

base class C {
  extend base: B;
  override fn F(unused self) -> i32 { return 20; }
}

class D {
  extend base: C;
  override fn F(unused self) -> i32 { return 30; }
}

fn ThroughA(obj: A*) -> i32 { return obj->F(); }
fn ThroughB(obj: B*) -> i32 { return obj->F(); }

fn Run() {
  var c: C = {.base = {.base = {}}};
  var d: D = {.base = {.base = {.base = {}}}};
  Core.Print(ThroughA(&c));
  Core.Print(ThroughB(&c));
  Core.Print(ThroughA(&d));
  Core.Print(ThroughB(&d));
}
