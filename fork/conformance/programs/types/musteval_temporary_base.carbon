// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH two live base subobjects have the same address after compile-time evaluation
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// Return the pointer in the base subobject of a derived class.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

base class B { var p: Item*; }
class D { extend base: B; var q: i32; }

musteval fn Mk(p: Item*) -> D { return {.base = {.p = p}, .q = 1}; }

fn Show(d: D, e: D) {
  Core.Print(if d.p == e.p then 1 else 0);
}

fn Run() {
  Show(Mk(({.n = 8} as Item).Address()), Mk(({.n = 8} as Item).Address()));
}
