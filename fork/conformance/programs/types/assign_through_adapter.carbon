// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// KNOWN-FAIL: OUTPUT-MISMATCH replacing a base through a final adapter overwrites the derived object's virtual table
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   7
//   2
//
// The adapter still names the base of the same live derived object.

import Core library "io";

base class B {
  var n: i32;
  virtual fn Id(self) -> i32 { return 1; }
}

class D {
  extend base: B;
  override fn Id(self) -> i32 { return 2; }
}

class A { adapt B; }

fn Call(p: B*) -> i32 { return p->Id(); }
fn Set(p: B*) { (*p as A) = ({.n = 7} as B) as A; }

fn Run() -> i32 {
  var d: D = {.base = {.n = 1}};
  Core.Print(Call(&d));
  Set(&d);
  Core.Print(d.n);
  Core.Print(Call(&d));
  return 0;
}
