// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -32
//
// A `Core.DestroyImpl` for one specific of a generic abstract class runs when an
// object whose base is that specific is destroyed, and only then
// (docs/design/values.md, "Core.SubobjectDestroy"). `c` has the base `A(i64)`,
// which has no `DestroyImpl`; `d` has the base `A(i32)`, which has one.

import Core library "io";

abstract class A(T: type) {
  var v: i32;
  abstract fn F(self: Self) -> i32;
}

impl A(i32) as Core.DestroyImpl {
  fn Op(unused ref self) { Core.Print(-32); }
}

class C {
  extend base: A(i64);
  var w: i32;
  override fn F(unused self: Self) -> i32 { return 1; }
}

class D {
  extend base: A(i32);
  var w: i32;
  override fn F(unused self: Self) -> i32 { return 2; }
}

fn Run() -> i32 {
  var c: C = {.base = {.v = 1}, .w = 2};
  Core.Print(c.F());
  var d: D = {.base = {.v = 1}, .w = 2};
  Core.Print(d.F());
  return 0;
}
