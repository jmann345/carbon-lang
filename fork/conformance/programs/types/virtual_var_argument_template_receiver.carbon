// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the deferred override call tries to copy the var argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   -13
//
// Only the derived receiver depends on a template parameter. The caller
// should destroy the same Token that the override modified.

import Core library "io";

class Token {
  var value: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.value); }
  }
}

fn Make() -> Token { return {.value = 3}; }

base class Base {
  virtual fn Take(unused self, var unused x: Token) -> i32 { return 0; }
}

class Derived(template Tag: type) {
  extend base: Base;
  var delta: i32;
  override fn Take(self, var x: Token) -> i32 {
    x.value += self.delta;
    return x.value;
  }
}

fn Run() {
  var d: Derived(i32) = {.base = {}, .delta = 10};
  let p: Base* = &d;
  Core.Print(p->Take(Make()));
}
