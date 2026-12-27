// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   128
//   28
//   28
//   77
//   128
//   28
//   28
//   77
//
// The first slot converts Arg to i32. The two abstract declarations add
// distinct slots that already take i32. A second override must preserve all
// three signatures in each specific, and leave the neighboring G alone.

import Core library "io";

class Arg { var n: i32; }
impl Arg as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.n + 100; }
}

base class Root(T: type) {
  virtual fn F(unused self, x: Arg) -> i32 { return x.n; }
  virtual fn G(unused self) -> i32 { return 77; }
}

abstract class First(T: type) {
  extend base: Root(T);
  abstract fn F(self, x: i32) -> i32;
}

abstract class Second(T: type) {
  extend base: First(T);
  abstract fn F(self, x: i32) -> i32;
}

base class Implementation(T: type) {
  extend base: Second(T);
  override fn F(unused self, x: i32) -> i32 { return 10 + x; }
}

base class Derived(T: type) {
  extend base: Implementation(T);
  override fn F(unused self, x: i32) -> i32 { return 20 + x; }
}

fn ThroughRootInt(obj: Root(i32)*) -> i32 { return obj->F({.n = 8}); }
fn ThroughFirstInt(obj: First(i32)*) -> i32 { return obj->F(8); }
fn ThroughSecondInt(obj: Second(i32)*) -> i32 { return obj->F(8); }
fn OtherInt(obj: Root(i32)*) -> i32 { return obj->G(); }
fn ThroughRootBool(obj: Root(bool)*) -> i32 { return obj->F({.n = 8}); }
fn ThroughFirstBool(obj: First(bool)*) -> i32 { return obj->F(8); }
fn ThroughSecondBool(obj: Second(bool)*) -> i32 { return obj->F(8); }
fn OtherBool(obj: Root(bool)*) -> i32 { return obj->G(); }

fn Run() {
  var int_value: Derived(i32) = {.base = {.base = {.base = {.base = {}}}}};
  Core.Print(ThroughRootInt(&int_value));
  Core.Print(ThroughFirstInt(&int_value));
  Core.Print(ThroughSecondInt(&int_value));
  Core.Print(OtherInt(&int_value));
  var bool_value: Derived(bool) = {.base = {.base = {.base = {.base = {}}}}};
  Core.Print(ThroughRootBool(&bool_value));
  Core.Print(ThroughFirstBool(&bool_value));
  Core.Print(ThroughSecondBool(&bool_value));
  Core.Print(OtherBool(&bool_value));
}
