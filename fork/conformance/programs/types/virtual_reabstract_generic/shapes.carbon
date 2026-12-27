// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

class Arg { var value: i32; }

impl Arg as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.value + 100; }
}

base class A(T: type) {
  virtual fn F(unused self, x: Arg) -> i32 { return x.value; }
}

abstract class B(U: type) {
  extend base: A(U);
  abstract fn F(self, x: i32) -> i32;
}

base class C(V: type) {
  extend base: B(V);
  override fn F(unused self, x: i32) -> i32 { return 20 + x; }
}

fn ThroughA(obj: A(i32)*) -> i32 { return obj->F({.value = 7}); }
fn ThroughB(obj: B(i32)*) -> i32 { return obj->F(7); }
fn ThroughABool(obj: A(bool)*) -> i32 { return obj->F({.value = 7}); }
fn ThroughBBool(obj: B(bool)*) -> i32 { return obj->F(7); }
