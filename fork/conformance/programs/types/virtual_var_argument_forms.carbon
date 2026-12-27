// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   -1
//   37
//
// `var` and `form(var T)` provide the same private storage in either
// direction. Neither Token can be copied. The reference between them
// still refers to the caller's variable.

import Core library "io";

class Token {
  var value: i32;
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(-1); }
  }
}

fn Make(value: i32) -> Token { return {.value = value}; }

base class Base {
  virtual fn Take(unused self, var unused left: Token, ref result: i32,
                  unused right:? form(var Token)) {
    result = 0;
  }
}

class Derived {
  extend base: Base;
  override fn Take(unused self, left:? form(var Token), result:? form(ref i32),
                   var right: Token) {
    result = left.value * 10 + right.value;
  }
}

fn Run() {
  var d: Derived = {.base = {}};
  var result: i32 = 0;
  let p: Base* = &d;
  p->Take(Make(3), ref result, Make(7));
  Core.Print(result);
}
