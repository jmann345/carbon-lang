// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   -13
//
// The initializer supplies the storage for a `var` parameter. A call through
// a base pointer needs no `Copy` implementation for the argument, even when
// it reaches an override.

import Core library "io";

class Token {
  var value: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.value); }
  }
}

fn Make() -> Token { return {.value = 3}; }

base class Base {
  virtual fn Add(unused self, var arg: Token) { Core.Print(arg.value); }
}

class Derived {
  extend base: Base;
  var delta: i32;
  override fn Add(self, var arg: Token) {
    arg.value += self.delta;
    Core.Print(arg.value);
  }
}

fn Run() {
  var d: Derived = {.base = {}, .delta = 10};
  let p: Base* = &d;
  p->Add(Make());
}
