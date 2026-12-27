// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the checker rejects a template-dependent base as final
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   13
//
// Checking the template-dependent base fails before the calls below can
// test whether the overrides forward the argument initialized by Make().

import Core library "io";

class Token { var value: i32; }
fn Make() -> Token { return {.value = 3}; }

base class Base(T: type) {
  virtual fn Take(unused self, var unused x: T) -> i32 { return 0; }
}

base class Mid(template T: type) {
  extend base: Base(T);
  override fn Take(unused self, var unused x: T) -> i32 { return 1; }
}

class Leaf {
  extend base: Mid(Token);
  override fn Take(unused self, var x: Token) -> i32 {
    x.value += 10;
    return x.value;
  }
}

fn Call(p: Base(Token)*) -> i32 { return p->Take(Make()); }

fn Run() {
  var mid: Mid(Token) = {.base = {}};
  var leaf: Leaf = {.base = {.base = {}}};
  Core.Print(Call(&mid));
  Core.Print(Call(&leaf));
}
